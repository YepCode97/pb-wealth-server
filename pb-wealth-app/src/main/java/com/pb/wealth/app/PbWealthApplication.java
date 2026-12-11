package com.pb.wealth.app;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableAsync;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * 香港私人银行微信小程序与内容管理后台服务入口。
 *
 * @author pb-wealth
 */
@EnableAsync
@EnableScheduling
@MapperScan("com.pb.wealth.app.**.mapper")
@SpringBootApplication(scanBasePackages = {"com.pb.wealth.framework", "com.pb.wealth.app"})
public class PbWealthApplication {

    public static void main(String[] args) {
        SpringApplication.run(PbWealthApplication.class, args);
    }
}
