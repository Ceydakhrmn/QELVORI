package com.qelvori;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class QelvoriApplication {

    public static void main(String[] args) {
        // accept DATABASE_URL in the postgresql://user:password@host/db form that hosting services hand out
        DatabaseUrl.toDataSourceProperties(System.getenv("DATABASE_URL")).forEach(System::setProperty);
        SpringApplication.run(QelvoriApplication.class, args);
    }
}
