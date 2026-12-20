import ballerina/ai;
import ballerina/http;
import ballerina/log;
import ballerinax/googleapis.chat;
import ballerinax/telegram;

listener ai:Listener chatAgentListener = new (listenOn = check http:getDefaultListener());

service /repo\-lens\-agent on chatAgentListener {
    resource function post chat(@http:Payload ai:ChatReqMessage request) returns ai:ChatRespMessage|error {
        string stringResult = check repo\-lens\-agent.run(request.message, request.sessionId);
        return {message: stringResult};
    }
}

listener telegram:Listener telegramListener = new (check http:getDefaultListener(), accessToken = string `${TG_KEY}`, callbackUrl = string `${CALLBACK_URL}`, serviceUrl = "https://api.telegram.org");

service telegram:TelegramService /repo\-lens\-agent/telegram on telegramListener {
    final telegram:Client telegramClient;

    function init() returns error? {
        self.telegramClient = check new ({accessToken: string `${TG_KEY}`});
    }

    remote function onMessage(telegram:Message message) returns error? {
        _ = start self.replyToTelegramMessage(message);
    }

    function replyToTelegramMessage(telegram:Message message) {
        string replyText;
        string? text = message.text;
        if text is () {
            replyText = "Sorry, I can only handle text messages right now.";
        } else {
            string|error result = repo\-lens\-agent.run(text, sessionId = "telegram:" + message.chat.id.toString());
            if result is error {
                log:printError("Agent run failed", result);
                replyText = "Sorry, something went wrong. Please try again.";
            } else {
                replyText = result;
            }
        }
        telegram:Message|error sent = self.telegramClient->sendMessage(message.chat.id, replyText);
        if sent is error {
            log:printError("Telegram send failed", sent);
        }
    }
}

listener chat:Listener chatListener = new (listenOn = 8000, auth = {
    private_key: "-----BEGIN PRIVATE KEY-----\nMIIEuwIBADANBgkqhkiG9w0BAQEFAASCBKUwggShAgEAAoIBAQC62Ilju7Y8ZFf+\nJtPQshtSrqkKkAwTkBtn9EuDuzS/Avt+qPHQQDWUKLjTEMQJvOXeqLTu1BTqB37w\nvYUG0OqPsNToHL0jQ/5Nyo20u0PvUuDNfXUO/a3L/RXg2MY1/CYF3+IvOzSHVdqv\n2FaPW/uuUQbn9znhjSJCSgv280zoxHMuW000S7LXLVGATiNJlzVhh3YcjLI4I1bH\nQAJDLnN+bxkmFPSmaFMmuv0FwMUlvC/DWIRJBFYsNSpRE1uz/v+i4NiZLffynqIQ\nRVkEtE4TKXAlxK7GZTYUkHa+EBiyFVikkQccCF/xpc/+IBz2GmQOPxrscp231609\nfKIMLSqtAgMBAAECgf8IsSFV9sKaxspoZWYAw7ywM0FMyCDe9qas0jwlcEoyaghg\nUGRjwA1JqJtNk2LREScUwDjBzDMs3nI32A2GuAK9CZQjw74f/SEF8cNgAhBVhihj\nZs/FbmS+pDXr+fsP/DaCyaGkv2ImjHrObYfH3a4dbdYS9G1IhTD7h18HHe1HclNe\nWcSM5poseHz5gfTYpNxybFrgCRopGWzTGVoi2XUerYewOQy5XCpJNqGXXcDKRvL+\noiJgdLYOM9Q7vGUJme5HqCD089COHymlbfqo++akMWeWP49nlVvaiQNZN4p2pIh9\nVAyZxfIpEEDHq6SKuR0Z9IJvnLru6FiW0g2d0H0CgYEA4p4QFcTcD28o6UeN99jQ\nz5r9Ce0tyugSIEMvVPqwY0EWgRgjaWWXnwHDPke5r2lf5KCgfNmmpiTy6f49cD17\naCCtllSNwbKDAL4fxjqOdJDcNYEQQa0qxQTDoh7AiezSpjgJCzgOsHFksjBI723t\nPEIwTGTtZfbmNiRTjAglXA8CgYEA0xJdyDgGvSneun8xCm2jpkNb3u5NzZnnT5oF\nD8z0O+RzqZYv2JusACaZxOUqrMGSwGhF3i3qdC4+3wQ/oDYcs3eGUmQaYBpkI2DG\nDe4dsqlSGj67CRQv5LwYACkFuNDypc9DuvlhO6z/jpq4mFsusmjef8VkVREIxlA0\nrtIdAYMCgYBY7PeY40ALWm5uZCLEkDMYVFRZMdYXWkvKlzKaoSjYOfFPxR4YPMJr\npfBsnw6xU6NKfvGbLHlllvgvdBG92pJzgOc9J37c9GTNxM2JJu9BtJqE8FllvEMd\nPspZ8sFRHjpm+XQrD9tLx6Ng/OuR8Mv4KmzzfWNe8KzTsBuMxqGKZwKBgQCVd5cT\ntqEHCYRg2rsWoGdX0LFZH7XW15qWowHcm42EcBV7zQ/auvpFLRCM/p+GsJlESVLY\nr/ksBqec8/w+brNKX2SuKZcH4QhyiRAXQzyijQbH8Q4vsqzrtErmqiYUJ1r9EdXr\nrLcvNCXQjT4VHdTmoB6XqmePWb21+YwlFENYEwKBgGQxb2AHHGzOrZaou9vlakoU\npqUAIdj5WoYv6HdCtl2Enyr42i1bffSOR20Yx6WXsubVE8J+/ap5sZeUrxET+1xn\nh4XXv6gkxOSeBqAcTsHm6niYhKPnQkOsmzUbHxf6gUqF4pIBCKAvMuhVAvPemMNO\nGCoil3nx6r9diAVUD4X6\n-----END PRIVATE KEY-----\n",
    client_email: "test-agent@the-formula-518302-g3.iam.gserviceaccount.com"
}, httpListenerConfig = {

});

@chat:ServiceConfig {
    endpointUrl: "https://qfgmh9d6yc-gw-p1.dp1.us.cloud.choreolabs.io/repo-lens"
}
service chat:ChatService on chatListener {
    remote function onMessage(chat:MessageEvent event, chat:MessageCaller caller)
            returns error? {
        check caller->respond();
        _ = start self.replyToChatMessage(event, caller);
    }

    function replyToChatMessage(chat:MessageEvent event, chat:MessageCaller caller) {
        string replyText;
        string? text = event.message.text;
        if text is () {
            replyText = "Sorry, I can only handle text messages right now.";
        } else {
            string|error result = repo\-lens\-agent.run(text, sessionId = "googlechat:" + (event.space?.name ?: "unknown"));
            if result is error {
                log:printError("Agent run failed", result);
                replyText = "Sorry, something went wrong. Please try again.";
            } else {
                replyText = result;
            }
        }
        chat:CreateMessageRequest reply = {text: replyText};
        chat:ChatThread? thread = event.message.thread;
        if thread is chat:ChatThread {
            reply.thread = thread;
        }
        chat:Message|error sent = caller->sendMessage(reply);
        if sent is error {
            log:printError("Google Chat send failed", sent);
        }
    }
}
