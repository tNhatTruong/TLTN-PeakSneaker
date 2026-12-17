package com.peaksneaker.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;

@Configuration
public class VnpayConfig {
    @Value("${vnp_PayUrl:https://sandbox.vnpaytest.vn/paymentv2/vpcpay.html}")
    public String vnp_PayUrl;

    @Value("${vnp_ReturnUrl:http://localhost:5173/vnpay-return}")
    public String vnp_ReturnUrl;

    @Value("${vnp_TmnCode:}")
    public String vnp_TmnCode;

    @Value("${vnp_HashSecret:}")
    public String vnp_HashSecret;

    @Value("${vnp_ApiUrl:https://sandbox.vnpaytest.vn/merchant_webapi/api/transaction}")
    public String vnp_ApiUrl;

    public String hmacSHA512(final String key, final String data) {
        try {
            if (key == null || data == null) {
                throw new NullPointerException();
            }
            final Mac hmac512 = Mac.getInstance("HmacSHA512");
            byte[] hmacKeyBytes = key.getBytes(StandardCharsets.UTF_8);
            final SecretKeySpec secretKey = new SecretKeySpec(hmacKeyBytes, "HmacSHA512");
            hmac512.init(secretKey);
            byte[] dataBytes = data.getBytes(StandardCharsets.UTF_8);
            byte[] result = hmac512.doFinal(dataBytes);
            StringBuilder sb = new StringBuilder(2 * result.length);
            for (byte b : result) {
                sb.append(String.format("%02x", b & 0xff));
            }
            return sb.toString();
        } catch (Exception ex) {
            return "";
        }
    }
}
