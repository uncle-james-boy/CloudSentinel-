const {
  DynamoDBClient,
  PutItemCommand,
  UpdateItemCommand,
} = require("@aws-sdk/client-dynamodb");
const {
  EC2Client,
  DescribeInstancesCommand,
  ModifyInstanceAttributeCommand,
} = require("@aws-sdk/client-ec2");
const { mockClient } = require("aws-sdk-client-mock");

// aws-sdk-client-mock intercepts SDK v3 client's send() calls, so these tests
// exercise the handler without making network calls to AWS or LocalStack.
const dynamodbMock = mockClient(DynamoDBClient);
const ec2Mock = mockClient(EC2Client);
const { handler } = require("../src/index");

const instanceId = "i-test1234567890abc";
const normalSecurityGroupId = "sg-normal123";
const quarantineSecurityGroupId = "sg-quarantine123";
const tableName = "cloudsentinel-incidents";

function snsEvent(message = { instance_id: instanceId }) {
  return {
    Records: [
      {
        Sns: {
          Message: JSON.stringify(message),
        },
      },
    ],
  };
}

beforeAll(() => {
  process.env.INCIDENTS_TABLE = tableName;
  process.env.NORMAL_SG_ID = normalSecurityGroupId;
  process.env.QUARANTINE_SG_ID = quarantineSecurityGroupId;
});

beforeEach(() => {
  dynamodbMock.reset();
  ec2Mock.reset();
});

afterAll(() => {
  delete process.env.INCIDENTS_TABLE;
  delete process.env.NORMAL_SG_ID;
  delete process.env.QUARANTINE_SG_ID;
});

describe("CloudSentinel remediation handler", () => {
  test("records the incident and swaps the instance to the quarantine SG", async () => {
    ec2Mock.on(DescribeInstancesCommand).resolves({
      Reservations: [
        {
          Instances: [
            {
              InstanceId: instanceId,
              SecurityGroups: [{ GroupId: normalSecurityGroupId }],
            },
          ],
        },
      ],
    });
    ec2Mock.on(ModifyInstanceAttributeCommand).resolves({});
    dynamodbMock.on(PutItemCommand).resolves({});
    dynamodbMock.on(UpdateItemCommand).resolves({});

    const response = await handler(snsEvent());

    expect(dynamodbMock.commandCalls(PutItemCommand)).toHaveLength(1);
    const putInput = dynamodbMock.commandCalls(PutItemCommand)[0].args[0].input;
    expect(putInput.TableName).toBe(tableName);
    expect(putInput.Item.incident_id.S).toBeTruthy();
    expect(putInput.Item.status.S).toBe("OPEN");
    expect(putInput.Item.message.S).toBe(JSON.stringify({ instance_id: instanceId }));

    expect(ec2Mock.commandCalls(ModifyInstanceAttributeCommand)).toHaveLength(1);
    expect(
      ec2Mock.commandCalls(ModifyInstanceAttributeCommand)[0].args[0].input
    ).toEqual({
      InstanceId: instanceId,
      Groups: [quarantineSecurityGroupId],
    });

    expect(response.statusCode).toBe(200);
    expect(JSON.parse(response.body).status).toBe("QUARANTINED");
    expect(dynamodbMock.commandCalls(UpdateItemCommand)).toHaveLength(1);
  });

  test("logs EC2 failure and stores remediation_error on the incident", async () => {
    const failure = new Error("Instance not found");
    const errorLog = jest.spyOn(console, "error").mockImplementation(() => {});
    dynamodbMock.on(PutItemCommand).resolves({});
    dynamodbMock.on(UpdateItemCommand).resolves({});
    ec2Mock.on(DescribeInstancesCommand).rejects(failure);

    await expect(handler(snsEvent())).rejects.toThrow("Instance not found");

    expect(errorLog).toHaveBeenCalledWith("CloudSentinel remediation failed", failure);
    expect(dynamodbMock.commandCalls(UpdateItemCommand)).toHaveLength(1);
    const updateInput = dynamodbMock.commandCalls(UpdateItemCommand)[0].args[0].input;
    expect(updateInput.TableName).toBe(tableName);
    expect(updateInput.UpdateExpression).toBe("SET remediation_error = :error");
    expect(updateInput.ExpressionAttributeValues[":error"].S).toBe("Instance not found");

    errorLog.mockRestore();
  });
});
