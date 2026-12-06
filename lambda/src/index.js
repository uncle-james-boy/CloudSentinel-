const crypto = require("node:crypto");
const { DynamoDBClient, PutItemCommand, UpdateItemCommand } = require("@aws-sdk/client-dynamodb");
const { EC2Client, DescribeInstancesCommand, ModifyInstanceAttributeCommand } = require("@aws-sdk/client-ec2");
const { marshall } = require("@aws-sdk/util-dynamodb");

const dynamodb = new DynamoDBClient({});
const ec2 = new EC2Client({});

// A fixed fallback keeps local demo messages usable when they are not JSON.
const MOCK_INSTANCE_ID = "i-587edf07de1e3d8ff";

function extractInstanceId(message) {
  try {
    const parsed = JSON.parse(message);
    if (typeof parsed.instance_id === "string" && parsed.instance_id.length > 0) {
      return parsed.instance_id;
    }
  } catch (error) {
    console.log("SNS message was not JSON; using mock instance ID", error.message);
  }

  console.log("SNS message did not contain instance_id; using mock instance ID");
  return MOCK_INSTANCE_ID;
}

exports.handler = async (event) => {
  console.log("Received SNS event", JSON.stringify(event));

  let incidentId;
  let tableName;

  try {
    const snsRecord = event?.Records?.[0]?.Sns;
    if (!snsRecord || typeof snsRecord.Message !== "string") {
      throw new Error("Expected an SNS event at event.Records[0].Sns.Message");
    }

    tableName = process.env.INCIDENTS_TABLE;
    const quarantineSgId = process.env.QUARANTINE_SG_ID;
    const normalSgId = process.env.NORMAL_SG_ID;
    if (!tableName || !quarantineSgId || !normalSgId) {
      throw new Error("INCIDENTS_TABLE, NORMAL_SG_ID, and QUARANTINE_SG_ID must be configured");
    }

    const message = snsRecord.Message;
    const instanceId = extractInstanceId(message);
    incidentId = crypto.randomUUID();
    const timestamp = new Date().toISOString();

    await dynamodb.send(new PutItemCommand({
      TableName: tableName,
      Item: marshall({
        incident_id: incidentId,
        timestamp,
        status: "OPEN",
        message,
      }),
    }));
    console.log("Recorded incident", incidentId, "for instance", instanceId);

    const described = await ec2.send(new DescribeInstancesCommand({
      InstanceIds: [instanceId],
    }));
    const instance = described.Reservations?.[0]?.Instances?.[0];
    if (!instance) {
      throw new Error(`EC2 instance ${instanceId} was not found`);
    }

    const currentGroupIds = (instance.SecurityGroups || []).map((group) => group.GroupId);
    console.log("Current security groups", currentGroupIds);

    if (!currentGroupIds.includes(quarantineSgId)) {
      // Setting Groups replaces the instance's current security-group list;
      // supplying only the quarantine SG isolates it from the normal SG.
      await ec2.send(new ModifyInstanceAttributeCommand({
        InstanceId: instanceId,
        Groups: [quarantineSgId],
      }));
      console.log("Applied quarantine security group", quarantineSgId, "to", instanceId);
    } else {
      console.log("Instance is already using the quarantine security group", instanceId);
    }

    await dynamodb.send(new UpdateItemCommand({
      TableName: tableName,
      Key: marshall({ incident_id: incidentId }),
      UpdateExpression: "SET #status = :status, instance_id = :instanceId",
      ExpressionAttributeNames: { "#status": "status" },
      ExpressionAttributeValues: marshall({
        ":status": "QUARANTINED",
        ":instanceId": instanceId,
      }),
    }));

    return {
      statusCode: 200,
      body: JSON.stringify({
        incident_id: incidentId,
        instance_id: instanceId,
        status: "QUARANTINED",
      }),
    };
  } catch (error) {
    console.error("CloudSentinel remediation failed", error);

    // Preserve the incident as OPEN and record any remediation failure details.
    if (incidentId && tableName) {
      try {
        await dynamodb.send(new UpdateItemCommand({
          TableName: tableName,
          Key: marshall({ incident_id: incidentId }),
          UpdateExpression: "SET remediation_error = :error",
          ExpressionAttributeValues: marshall({ ":error": error.message || String(error) }),
        }));
      } catch (updateError) {
        console.error("Could not record remediation error", updateError);
      }
    }

    throw error;
  }
};
