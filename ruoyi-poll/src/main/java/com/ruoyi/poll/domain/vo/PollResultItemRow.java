package com.ruoyi.poll.domain.vo;

/**
 * 结果行里的分项 JSON（归档时解析）
 */
public class PollResultItemRow
{
    private Long targetId;

    private String subItemsJson;

    public Long getTargetId()
    {
        return targetId;
    }

    public void setTargetId(Long targetId)
    {
        this.targetId = targetId;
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
