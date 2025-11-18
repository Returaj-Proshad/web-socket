// HttpHandshakeInterceptor.java
package com.returaj.websocket.websocket.interceptor;

import org.springframework.http.server.ServerHttpRequest;
import org.springframework.http.server.ServerHttpResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.WebSocketHandler;
import org.springframework.web.socket.server.HandshakeInterceptor;

import java.util.Map;
@Component
public class HttpHandshakeInterceptor implements HandshakeInterceptor {

    @Override
    public boolean beforeHandshake(ServerHttpRequest request, ServerHttpResponse response,
                                   WebSocketHandler wsHandler, Map<String, Object> attributes) throws Exception {
        // Extract authentication token or other parameters from the request
        String token = request.getHeaders().getFirst("Authorization");
        if (token != null && isValidToken(token)) {
            attributes.put("user", extractUserFromToken(token));
            return true;
        }
        return false; // Reject handshake if token is invalid
    }

    @Override
    public void afterHandshake(ServerHttpRequest request, ServerHttpResponse response,
                               WebSocketHandler wsHandler, Exception exception) {
        // Post-handshake logic
    }

    private boolean isValidToken(String token) {
        // Implement token validation logic
        return true;
    }

    private String extractUserFromToken(String token) {
        // Extract user information from token
        return "user123";
    }
}