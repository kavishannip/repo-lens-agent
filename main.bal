import ballerina/ai;
import ballerina/http;
import ballerina/log;
import ballerinax/telegram;

listener ai:Listener chatAgentListener = new (listenOn = check http:getDefaultListener());

service /repo\-lens\-agent on chatAgentListener {
    resource function post chat(@http:Payload ai:ChatReqMessage request) returns ai:ChatRespMessage|error {
        string stringResult = check repo\-lens\-agent.run(request.message, request.sessionId);
        return {message: stringResult};
    }
}

listener telegram:Listener telegramListener = new (check http:getDefaultListener(), accessToken = string `${TG_KEY}`, callbackUrl = string `${CALLBACK_URL}`, serviceUrl = "https://api.telegram.org");

service telegram:TelegramService /repo\-lens\-agent/teligram on telegramListener {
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

