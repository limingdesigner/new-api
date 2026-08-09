FROM calciumion/new-api:latest

ENV TZ=Asia/Shanghai

WORKDIR /data

EXPOSE 7860

CMD ["/new-api", "--port", "7860", "--log-dir", "/data/logs"]
