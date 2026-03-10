FROM almalinux:8-minimal

ARG USER_UID=1000
ARG USER_GID=1000
ARG USERNAME=dev
ARG TERRAFORM_VERSION=1.14.6
ARG KUBECTL_VERSION=v1.35.0
ARG HELM_VERSION=v4.1.1
ARG OC_VERSION=4.18.35
ARG TARGETARCH=arm64   # CPUアーキテクチャによって変更(amd64 / arm64)

RUN microdnf update -y && \
    microdnf install -y shadow-utils sudo git jq openssl curl iputils procps tar gzip unzip python39 python39-pip && \
    \
    # non-root user
    if getent group ${USER_GID}; then groupdel $(getent group ${USER_GID} | cut -d: -f1); fi && \
    if id -u ${USER_UID} >/dev/null 2>&1; then userdel -r $(id -nu ${USER_UID}); fi && \
    groupadd -g ${USER_GID} ${USERNAME} && \
    useradd -m -u ${USER_UID} -g ${USER_GID} -s /bin/bash ${USERNAME} && \
    \
    # Python + pip + awscli + tflocal
    alternatives --install /usr/bin/python3 python3 /usr/bin/python3.9 2 && \
    python3 -m ensurepip && python3 -m pip install --no-cache-dir --upgrade pip && \
    pip3 install --no-cache-dir awscli-local terraform-local && \
    \
    # aws cli
    if [ "$TARGETARCH" = "amd64" ]; then \
    	curl -L https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip -o awscliv2.zip; \
	else \
		curl -L https://awscli.amazonaws.com/awscli-exe-linux-aarch64.zip -o awscliv2.zip; \
	fi && unzip awscliv2.zip && ./aws/install && rm -rf awscliv2.zip aws && \
	\
    # kubectl
    if [ "$TARGETARCH" = "amd64" ]; then \
        curl -L https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl -o /usr/local/bin/kubectl; \
    else \
        curl -L https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/arm64/kubectl -o /usr/local/bin/kubectl; \
    fi && chmod +x /usr/local/bin/kubectl && \
    \
    # Helm
    if [ "$TARGETARCH" = "amd64" ]; then \
        curl -L https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz -o helm.tar.gz; \
    else \
        curl -L https://get.helm.sh/helm-${HELM_VERSION}-linux-arm64.tar.gz -o helm.tar.gz; \
    fi && \
    tar -xzf helm.tar.gz && mv linux-*/helm /usr/local/bin/helm && rm -rf helm.tar.gz linux-* && \
    \
    # Terraform
    if [ "$TARGETARCH" = "amd64" ]; then \
        curl -LO https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip; \
    else \
        curl -LO https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_arm64.zip; \
    fi && \
    unzip terraform_${TERRAFORM_VERSION}_linux_*.zip && mv terraform /usr/local/bin/ && rm terraform_${TERRAFORM_VERSION}_linux_*.zip && \
    \
    # OpenShift CLI (oc)
    if [ "$TARGETARCH" = "amd64" ]; then \
        curl -LO https://mirror.openshift.com/pub/openshift-v4/clients/ocp/${OC_VERSION}/openshift-client-linux-amd64-rhel8.tar.gz; \
    else \
        curl -LO https://mirror.openshift.com/pub/openshift-v4/clients/ocp/${OC_VERSION}/openshift-client-linux-arm64-rhel8.tar.gz; \
    fi && \
    tar -xzf openshift-client-linux-*.tar.gz && mv oc /usr/local/bin/ && rm -f openshift-client-linux-*.tar.gz

ENV LOCALSTACK_HOSTNAME=localstack \
    AWS_ENDPOINT_URL=http://localstack:4566 \
    AWS_DEFAULT_REGION=ap-northeast-1 \
    PATH="/usr/local/bin:$PATH"

WORKDIR /workspace
USER ${USERNAME}
CMD ["/bin/bash"]