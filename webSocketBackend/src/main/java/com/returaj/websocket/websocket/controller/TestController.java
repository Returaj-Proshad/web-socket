// Add this class temporarily to your project
package com.returaj.websocket.websocket.controller;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class TestController {
    private static final Logger log = LoggerFactory.getLogger(TestController.class);

    @GetMapping("/ws")
    public String testWebSocketPath() {
        log.warn("!!!!!!!!!! TestController.ws() was called. DispatcherServlet is handling the WebSocket path. !!!!!!!!!!");
        return "This is an HTTP response, not a WebSocket upgrade.";
    }
}