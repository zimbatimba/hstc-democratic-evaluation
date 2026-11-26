package com.ruoyi.poll.domain.vo;

/**
 * 对象新增/修改请求体（班子、干部共用）
 * <p>
 * 班子不填 gh/zw；干部必须填 gh。targetType 由路径 /{bz|gb} 决定，这里只做透传。
 */
public class PollTargetVo
{
    private Long id;

    private Long batchId;

    private Integer targetType;

    private String deptType;

    private String mc;

    private String szdw;

    private String gh;

    private String zw;

    private Integer sort;

    private String status;

    public Long getId()
    {
        return id;
    }

    public void setId(Long id)
    {
        this.id = id;
    }

    public Long getBatchId()
    {
        return batchId;
    }

    public void setBatchId(Long batchId)
    {
        this.batchId = batchId;
    }

    public Integer getTargetType()
    {
        return targetType;
    }

    public void setTargetType(Integer targetType)
    {
        this.targetType = targetType;
    }

    public String getDeptType()
    {
        return deptType;
    }

    public void setDeptType(String deptType)
    {
        this.deptType = deptType;
    }

    public String getMc()
    {
        return mc;
    }

    public void setMc(String mc)
    {
        this.mc = mc;
    }

    public String getSzdw()
    {
        return szdw;
    }

    public void setSzdw(String szdw)
    {
        this.szdw = szdw;
    }

    public String getGh()
    {
        return gh;
    }

    public void setGh(String gh)
    {
        this.gh = gh;
    }

    public String getZw()
    {
        return zw;
    }

    public void setZw(String zw)
    {
        this.zw = zw;
    }

    public Integer getSort()
    {
        return sort;
    }

    public void setSort(Integer sort)
    {
        this.sort = sort;
    }

    public String getStatus()
    {
        return status;
    }

    public void setStatus(String status)
    {
        this.status = status;
    }
}
