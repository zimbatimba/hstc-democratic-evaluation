package com.ruoyi.poll.domain.vo;

import java.math.BigDecimal;

/**
 * 提交测评结果统一入参（双域收敛）
 * <p>
 * 上层只填这个结构，由各域实现自己转成 PollBzResult / PollGbResult。
 */
public class PollResultInsertBo
{
    private Long taskId;

    private Long targetId;

    /** 评价主体快照 BEN/MID/LEADER */
    private String identityType;

    /** 票根 UUID32，与工号无推导关系 */
    private String ticketCode;

    /** 总体评价折算分 */
    private BigDecimal overallScore;

    /** {"ztpj":"A","item1":"A",...} */
    private String subItemsJson;

    public Long getTaskId()
    {
        return taskId;
    }

    public void setTaskId(Long taskId)
    {
        this.taskId = taskId;
    }

    public Long getTargetId()
    {
        return targetId;
    }

    public void setTargetId(Long targetId)
    {
        this.targetId = targetId;
    }

    public String getIdentityType()
    {
        return identityType;
    }

    public void setIdentityType(String identityType)
    {
        this.identityType = identityType;
    }

    public String getTicketCode()
    {
        return ticketCode;
    }

    public void setTicketCode(String ticketCode)
    {
        this.ticketCode = ticketCode;
    }

    public BigDecimal getOverallScore()
    {
        return overallScore;
    }

    public void setOverallScore(BigDecimal overallScore)
    {
        this.overallScore = overallScore;
    }

    public String getSubItemsJson()
    {
        return subItemsJson;
    }

    public void setSubItemsJson(String subItemsJson)
    {
        this.subItemsJson = subItemsJson;
    }
}