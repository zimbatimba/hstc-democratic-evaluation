package com.ruoyi.poll.domain.vo;

import com.ruoyi.common.annotation.Excel;

/**
 * 未交名单行：某个评议人还差几条没交。
 * 用于「催票」——导出后按单位发给联络员。
 *
 * @author ruoyi
 */
public class PollUnsentItem
{
    /** 工号 */
    @Excel(name = "工号")
    private String userId;

    /** 姓名 */
    @Excel(name = "姓名")
    private String xm;

    /** 所在单位 */
    @Excel(name = "所在单位")
    private String szdw;

    /** 身份 */
    @Excel(name = "身份", readConverterExp = "BEN=本单位教职工,MID=中层干部,LEADER=校领导")
    private String identityType;

    /** 应评总数 */
    @Excel(name = "应评条数")
    private Integer total;

    /** 已交条数 */
    @Excel(name = "已交条数")
    private Integer done;

    /** 还差条数 */
    @Excel(name = "未交条数")
    private Integer remain;

    public String getUserId()
    {
        return userId;
    }

    public void setUserId(String userId)
    {
        this.userId = userId;
    }

    public String getXm()
    {
        return xm;
    }

    public void setXm(String xm)
    {
        this.xm = xm;
    }

    public String getSzdw()
    {
        return szdw;
    }

    public void setSzdw(String szdw)
    {
        this.szdw = szdw;
    }

    public String getIdentityType()
    {
        return identityType;
    }

    public void setIdentityType(String identityType)
    {
        this.identityType = identityType;
    }

    public Integer getTotal()
    {
        return total;
    }

    public void setTotal(Integer total)
    {
        this.total = total;
    }

    public Integer getDone()
    {
        return done;
    }

    public void setDone(Integer done)
    {
        this.done = done;
    }

    public Integer getRemain()
    {
        return remain;
    }

    public void setRemain(Integer remain)
    {
        this.remain = remain;
    }
}