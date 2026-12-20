import ballerina/ai;
import ballerina/http;
import ballerina/log;

listener ai:Listener chatAgentListener = new (listenOn = check http:getDefaultListener());

service /repo\-lens\-agent on chatAgentListener {
    resource function post chat(@http:Payload ai:ChatReqMessage request) returns ai:ChatRespMessage|error {
        string stringResult = check repo\-lens\-agent.run(request.message, request.sessionId);
        return {message: stringResult};
    }
}

listener http:Listener gchatListener = check http:getDefaultListener();

service /repo\-lens\-agent/gchat on gchatListener {
    resource function post .(@http:Payload json event) returns http:Ok {
        boolean isAddon = event.chat is map<json>;
        log:printInfo("Received Google Chat event", isAddon = isAddon, payload = event.toJsonString());
        json|error msg = isAddon ? event.chat.messagePayload.message : event.message;
        json|error space = isAddon ? event.chat.messagePayload.space : event.space;

        if msg is error {
            return {body: {}};
        }

        json|error argText = msg.argumentText;
        json|error rawText = msg.text;
        string text = argText is string ? argText.trim() : (rawText is string ? rawText.trim() : "");
        string replyText;
        if text.length() == 0 {
            replyText = "Sorry, I can only handle text messages right now.";
        } else {
            string sessionId = "googlechat:unknown";
            if space is json {
                json|error spaceName = space.name;
                if spaceName is string {
                    sessionId = "googlechat:" + spaceName;
                }
            }
            string|error result = repo\-lens\-agent.run(text, sessionId = sessionId);
            if result is error {
                log:printError("Agent run failed", result);
                replyText = "Sorry, something went wrong. Please try again.";
            } else {
                replyText = result;
            }
        }

        if isAddon {
            return {
                body: {
                    hostAppDataAction: {
                        chatDataAction: {
                            createMessageAction: {
                                message: {text: replyText}
                            }
                        }
                    }
                }
            };
        }
        return {body: {text: replyText}};
    }
}
