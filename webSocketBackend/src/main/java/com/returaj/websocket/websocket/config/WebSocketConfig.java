// WebSocketConfig.java
package com.returaj.websocket.websocket.config;

import com.returaj.websocket.websocket.ws.RealtimeHandler;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.socket.config.annotation.EnableWebSocket;
import org.springframework.web.socket.config.annotation.WebSocketConfigurer;
import org.springframework.web.socket.config.annotation.WebSocketHandlerRegistry;

@Configuration
@EnableWebSocket
public class WebSocketConfig implements WebSocketConfigurer {

    private final RealtimeHandler realtimeHandler;

    // The interceptor is no longer needed, so we remove it from the constructor
    public WebSocketConfig(RealtimeHandler realtimeHandler) {
        this.realtimeHandler = realtimeHandler;
    }

    @Override
    public void registerWebSocketHandlers(WebSocketHandlerRegistry registry) {
        // Use a distinct path like "/websocket" to avoid conflicts with the DispatcherServlet
        // The .addInterceptors() line is removed
        registry.addHandler(realtimeHandler, "/websocket")
                .setAllowedOrigins("*"); // Using "*" for simplicity during local dev
    }
}