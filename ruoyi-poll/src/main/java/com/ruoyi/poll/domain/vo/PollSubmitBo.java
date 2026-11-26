package com.ruoyi.poll.domain.vo;

import java.util.Map;

/**
 * 提交测评的入参。
 * <p>
 * 只带明细ID + 选择，不带工号、不带对象ID —— 服务端从明细行反查对象，
 * 防止前端伪造别人的票。
 *
 * @author ruoyi
 */
public class PollSubmitBo
{
    /** 对象类型：bz / gb */
    private String type;

    /** 明细行ID */
    private Long detailId;

    /** 总体评价等次：A/B/C/D/E */
    private String overall;

    /** 分项：key=item1..itemN，value=A~E */
    private Map<String, String> subItems;

    public String getType()
    {
        return type;
    }

    public void setType(String type)
    {
        this.type = type;
    }

    public Long getDetailId()
    {
        return detailId;
    }

    public void setDetailId(Long detailId)
    {
        this.detailId = detailId;
    }

    public String getOverall()
    {
        return overall;
    }

    public void setOverall(String overall)
    {
        this.overall = overall;
    }

    public Map<String, String> getSubItems()
    {
        return subItems;
    }

    public void setSubItems(Map<String, String> subItems)
    {
        this.subItems = subItems;
    }
}