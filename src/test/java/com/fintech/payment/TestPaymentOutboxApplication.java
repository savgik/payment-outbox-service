package com.fintech.payment;

import org.springframework.boot.SpringApplication;

public class TestPaymentOutboxApplication {

	public static void main(String[] args) {
		SpringApplication.from(PaymentOutboxApplication::main).with(TestcontainersConfiguration.class).run(args);
	}

}
