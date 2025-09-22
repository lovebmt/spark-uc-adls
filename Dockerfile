FROM apache/spark:3.5.6-scala2.12-java11-python3-ubuntu

USER root

# Install additional dependencies
RUN apt-get update && apt-get install -y wget curl && rm -rf /var/lib/apt/lists/*

# Create jars directory and copy JAR files
RUN mkdir -p /opt/spark/jars
COPY jars/* /opt/spark/jars/

# Set environment variables
ENV SPARK_CLASSPATH="/opt/spark/jars/*"
ENV JAVA_HOME="/opt/java/openjdk"

# Copy the entry script
COPY entry-script.sh /opt/spark/entry-script.sh
RUN chmod +x /opt/spark/entry-script.sh

# Set working directory
WORKDIR /opt/spark

# Default command
CMD ["./entry-script.sh"]
