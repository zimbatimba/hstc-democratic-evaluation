package com.ruoyi.poll.support.domain;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.poll.constant.PollEnums.TargetType;

/**
 * 双域路由：TargetType -> 具体域
 * <p>
 * 全项目只有这一处按类型选域。调用方按需取窄接口（TargetStore/DetailStore/ResultStore），
 * 需要全部能力时才取 PollDomain。
 */
@Component
public class PollDomainRouter
{
    @Autowired
    private BzDomain bzDomain;

    @Autowired
    private GbDomain gbDomain;

    public PollDomain domain(TargetType type)
    {
        if (type == null)
        {
            throw new ServiceException("对象类型不能为空");
        }
        switch (type)
        {
            case BZ:
                return bzDomain;
            case GB:
                return gbDomain;
            default:
                throw new ServiceException("不支持的对象类型：" + type);
        }
    }

    /** 按数据库 target_type（1/2）取域 */
    public PollDomain domain(Long targetType)
    {
        return domain(TargetType.fromCode(targetType == null ? null : targetType.intValue()));
    }

    public TargetStore targets(TargetType type)
    {
        return domain(type);
    }

    public DetailStore details(TargetType type)
    {
        return domain(type);
    }

    public DetailStore details(Long targetType)
    {
        return domain(targetType);
    }

    public ResultStore results(TargetType type)
    {
        return domain(type);
    }

    public ResultStore results(Long targetType)
    {
        return domain(targetType);
    }
}