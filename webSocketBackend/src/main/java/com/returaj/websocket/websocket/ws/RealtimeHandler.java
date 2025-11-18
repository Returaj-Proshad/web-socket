// RealtimeHandler.java
package com.returaj.websocket.websocket.ws;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.*;
import org.springframework.web.socket.handler.TextWebSocketHandler;

import java.io.IOException;
import java.time.LocalDateTime;
import java.util.Collections;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

@Component
public class RealtimeHandler extends TextWebSocketHandler {
    private static final Logger log = LoggerFactory.getLogger(RealtimeHandler.class);

    private final ObjectMapper objectMapper;
    private final Set<WebSocketSession> sessions = Collections.newSetFromMap(new ConcurrentHashMap<>());
    // The sessionUsers map is less useful without authentication, but we can keep it for now
    // or remove it. Let's keep it for potential future use.
    private final Map<WebSocketSession, String> sessionUsers = new ConcurrentHashMap<>();
    private final ScheduledExecutorService heartbeatExecutor = Executors.newSingleThreadScheduledExecutor();

    @Autowired
    public RealtimeHandler(ObjectMapper objectMapper) {
        this.objectMapper = objectMapper;
        heartbeatExecutor.scheduleAtFixedRate(this::sendHeartbeat, 30, 30, TimeUnit.SECONDS);
    }

    @Override
    public void afterConnectionEstablished(WebSocketSession session) throws Exception {
        sessions.add(session);

        // Since we don't have the interceptor, we don't have a user ID.
        // We'll just use the session ID for logging.
        log.info("WS connected: {}", session.getId());

        sendMessage(session, createMessage("welcome", "Connected to server",
                Map.of("sessionId", session.getId(), "timestamp", LocalDateTime.now())));

        // No user to announce joining, so we can remove this broadcast.
        // broadcastToOthers(session, createMessage("user_joined", user + " joined the chat", ...));
    }

    @Override
    protected void handleTextMessage(WebSocketSession session, TextMessage message) throws Exception {
        String payload = message.getPayload();
        // We don't have a user ID, so we'll just use the session ID.
        log.info("Received from {}: {}", session.getId(), payload);

        // For simplicity, let's just broadcast all messages.
        // You can keep the more complex message parsing if you want.
        broadcastMessage(session.getId(), payload);
    }

    @Override
    public void afterConnectionClosed(WebSocketSession session, CloseStatus status) throws Exception {
        sessions.remove(session);
        sessionUsers.remove(session);
        log.info("WS disconnected: {} -> {}", session.getId(), status);

        // No user to announce leaving.
        // broadcast(createMessage("user_left", user + " left the chat", ...));
    }

    @Override
    public void handleTransportError(WebSocketSession session, Throwable exception) throws Exception {
        log.error("Transport error for session {}: {}", session.getId(), exception.getMessage());
        sessions.remove(session);
        sessionUsers.remove(session);
    }

    public void broadcast(String payload) {
        TextMessage msg = new TextMessage(payload);
        sessions.forEach(s -> {
            try {
                if (s.isOpen()) s.sendMessage(msg);
            } catch (Exception e) {
                log.warn("Failed to send to {}: {}", s.getId(), e.getMessage());
            }
        });
    }

    public void sendMessage(WebSocketSession session, String message) {
        try {
            if (session.isOpen()) {
                session.sendMessage(new TextMessage(message));
            }
        } catch (IOException e) {
            log.error("Failed to send message to session {}: {}", session.getId(), e.getMessage());
        }
    }

    // Using session ID instead of user ID
    private void broadcastMessage(String senderId, String payload) {
        String messageWithSender = createMessage("message", payload,
                Map.of("sender", senderId, "timestamp", LocalDateTime.now()));
        broadcast(messageWithSender);
    }

    private void sendHeartbeat() {
        String heartbeatMessage = createMessage("heartbeat", "ping",
                Map.of("timestamp", LocalDateTime.now()));
        broadcast(heartbeatMessage);
    }

    private String createMessage(String type, String content, Map<String, Object> metadata) {
        try {
            Map<String, Object> message = Map.of(
                    "type", type,
                    "content", content,
                    "metadata", metadata
            );
            return objectMapper.writeValueAsString(message);
        } catch (Exception e) {
            log.error("Error creating message: {}", e.getMessage());
            return "{\"type\":\"error\",\"content\":\"Message creation failed\"}";
        }
    }
    // RealtimeHandler.java
// ... (add this method anywhere inside the class)

    public int getConnectionStats() {
        // The 'sessions' set is thread-safe, so we can safely get its size.
        return sessions.size();
    }
}