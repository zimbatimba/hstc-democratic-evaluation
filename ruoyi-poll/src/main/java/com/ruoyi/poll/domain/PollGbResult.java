package com.ruoyi.poll.domain;

import java.math.BigDecimal;
import java.util.Date;

/**
 * 干部匿名结果 poll_gb_result（v3.1）
 */
public class PollGbResult
{
    private Long id;
    private Long taskId;
    private Long targetId;
    private String identityType;
    private String ticketCode;
    private BigDecimal overallScore;
    private String subItemsJson;
    private Date createTime;

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getTaskId() { return taskId; }
    public void setTaskId(Long taskId) { this.taskId = taskId; }
    public Long getTargetId() { return targetId; }
    public void setTargetId(Long targetId) { this.targetId = targetId; }
    public String getIdentityType() { return identityType; }
    public void setIdentityType(String identityType) { this.identityType = identityType; }
    public String getTicketCode() { return ticketCode; }
    public void setTicketCode(String ticketCode) { this.ticketCode = ticketCode; }
    public BigDecimal getOverallScore() { return overallScore; }
    public void setOverallScore(BigDecimal overallScore) { this.overallScore = overallScore; }
    public String getSubItemsJson() { return subItemsJson; }
    public void setSubItemsJson(String subItemsJson) { this.subItemsJson = subItemsJson; }
    public Date getCreateTime() { return createTime; }
    public void setCreateTime(Date createTime) { this.createTime = createTime; }
}
