// MessageController.java
package com.returaj.websocket.websocket.controller;

import com.returaj.websocket.websocket.ws.RealtimeHandler;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api")
public class MessageController {
    private final RealtimeHandler handler;

    public MessageController(RealtimeHandler handler) {
        this.handler = handler;
    }

    @PostMapping("/broadcast")
    public ResponseEntity<String> broadcast(@RequestBody BroadcastRequest request) {
        handler.broadcast(request.getMessage());
        return ResponseEntity.ok("Message broadcasted successfully");
    }

    // New endpoint to get statistics
    // MessageController.java
// ...

    // New endpoint to get statistics
    @GetMapping("/stats")
    public ResponseEntity<ConnectionStats> getStats() {
        // This will now work because we added the method to RealtimeHandler
        int activeConnections = handler.getConnectionStats();
        return ResponseEntity.ok(new ConnectionStats(activeConnections));
    }

// ... (rest of the class is fine)

    // Request DTO for broadcast
    public static class BroadcastRequest {
        private String message;

        public String getMessage() {
            return message;
        }

        public void setMessage(String message) {
            this.message = message;
        }
    }

    // Response DTO for stats
    public static class ConnectionStats {
        private int activeConnections;

        public ConnectionStats(int activeConnections) {
            this.activeConnections = activeConnections;
        }

        public int getActiveConnections() {
            return activeConnections;
        }
    }
}