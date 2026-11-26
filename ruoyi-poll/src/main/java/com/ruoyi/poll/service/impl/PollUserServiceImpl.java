package com.ruoyi.poll.service.impl;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.poll.constant.PollConstants;
import com.ruoyi.poll.domain.PollUser;
import com.ruoyi.poll.domain.vo.PollUserItem;
import com.ruoyi.poll.mapper.PollUserMapper;
import com.ruoyi.poll.service.IPollUserService;
import com.ruoyi.poll.support.PollGuard;

/**
 * 名册管理（M2，v3.1）
 * <p>
 * 规则：
 * 1) 同届 gh 唯一；导入按 (batch_id, gh) upsert，不 delete+insert；
 * 2) 工号/姓名/单位必填（派发靠 szdw 文本匹配）；身份只能是 BEN/MID/LEADER；
 * 3) 已下发后名册只读（PollGuard）；
 * 4) 删除只删名册，不删 sys_user；已投票的人拒绝删除。
 */
@Service
public class PollUserServiceImpl implements IPollUserService
{
    @Autowired
    private PollUserMapper pollUserMapper;

    @Autowired
    private PollGuard pollGuard;

    @Override
    public PollUser selectPollUserById(Long batchId, Long id)
    {
        return pollUserMapper.selectPollUserById(batchId, id);
    }

    @Override
    public List<PollUserItem> selectPollUserList(PollUserItem query)
    {
        return pollUserMapper.selectPollUserList(query);
    }

    @Override
    public List<String> selectUnitList(Long batchId)
    {
        return pollUserMapper.selectUnitList(batchId);
    }

    @Override
    public int insertPollUser(PollUser pollUser)
    {
        Long batchId = pollUser.getBatchId();
        pollGuard.assertEditable(batchId);
        normalize(pollUser);

        if (pollUserMapper.selectPollUserByGh(batchId, pollUser.getGh()) != null)
        {
            throw new ServiceException("工号已存在：" + pollUser.getGh());
        }
        return pollUserMapper.insertPollUser(pollUser);
    }

    @Override
    public int updatePollUser(PollUser pollUser)
    {
        Long batchId = pollUser.getBatchId();
        if (pollUser.getId() == null)
        {
            throw new ServiceException("缺少名册 id");
        }
        pollGuard.assertEditable(batchId);
        // 修改不要求传工号（工号不可改），只校验可改字段
        normalizeForUpdate(pollUser);
        return pollUserMapper.updatePollUser(pollUser);
    }

    @Override
    public int updateStatus(Long batchId, Long id, String status)
    {
        if (id == null)
        {
            throw new ServiceException("缺少名册 id");
        }
        pollGuard.assertEditable(batchId);
        if (!"0".equals(status) && !"1".equals(status))
        {
            throw new ServiceException("状态只能是 0（正常）或 1（停用）");
        }
        return pollUserMapper.updateStatus(batchId, id, status);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deletePollUserByIds(Long batchId, Long[] ids)
    {
        if (ids == null || ids.length == 0)
        {
            return 0;
        }
        // 已下发后名册锁定，连删除也不允许
        pollGuard.assertEditable(batchId);
        int submitted = pollUserMapper.countSubmittedByIds(batchId, ids);
        if (submitted > 0)
        {
            throw new ServiceException("选中的评议人本届已提交过 " + submitted + " 条测评，不能删除；如已离岗，请把状态改为停用");
        }
        return pollUserMapper.deletePollUserByIds(batchId, ids);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public String importUsers(Long batchId, List<PollUser> list)
    {
        if (batchId == null)
        {
            throw new ServiceException("请先选择届");
        }
        if (list == null || list.isEmpty())
        {
            return "导入失败：表格里没有数据";
        }
        pollGuard.assertEditable(batchId);

        int insert = 0;
        int update = 0;
        StringBuilder fail = new StringBuilder();
        for (int i = 0; i < list.size(); i++)
        {
            PollUser u = list.get(i);
            int row = i + 2; // Excel 第 2 行开始是数据
            String error = validate(u);
            if (error != null)
            {
                fail.append("第").append(row).append("行：").append(error).append("；");
                continue;
            }
            normalize(u);
            u.setBatchId(batchId);

            PollUser exists = pollUserMapper.selectPollUserByGh(batchId, u.getGh());
            if (exists == null)
            {
                pollUserMapper.insertPollUser(u);
                insert++;
            }
            else
            {
                // 工号是业务唯一键：存在则按 gh 更新，不重建行，保证代理 id 稳定
                u.setId(exists.getId());
                pollUserMapper.updatePollUser(u);
                update++;
            }
        }

        String msg = "新增 " + insert + " 条，更新 " + update + " 条";
        if (fail.length() > 0)
        {
            msg += "，失败 " + (list.size() - insert - update) + " 条：" + fail;
        }
        return msg;
    }

    /**
     * 校验一行导入数据，返回错误信息；合格返回 null。
     */
    private String validate(PollUser u)
    {
        if (u == null)
        {
            return "空行";
        }
        if (StringUtils.isEmpty(u.getGh()))
        {
            return "工号不能为空";
        }
        if (StringUtils.isEmpty(u.getXm()))
        {
            return "姓名不能为空";
        }
        if (StringUtils.isEmpty(u.getSzdw()))
        {
            return "所在单位不能为空";
        }
        String identity = u.getCurrentIdentity();
        if (StringUtils.isNotEmpty(identity)
                && !PollConstants.IDENTITY_BEN.equals(identity)
                && !PollConstants.IDENTITY_MID.equals(identity)
                && !PollConstants.IDENTITY_LEADER.equals(identity))
        {
            return "身份只能是 BEN/MID/LEADER";
        }
        String status = u.getStatus();
        if (StringUtils.isNotEmpty(status) && !"0".equals(status) && !"1".equals(status))
        {
            return "状态只能是 0/1";
        }
        return null;
    }

    /**
     * 修改时的默认值与校验：工号不可改，因此不校验 gh。
     */
    private void normalizeForUpdate(PollUser u)
    {
        if (StringUtils.isEmpty(u.getXm()))
        {
            throw new ServiceException("姓名不能为空");
        }
        if (StringUtils.isEmpty(u.getSzdw()))
        {
            throw new ServiceException("所在单位不能为空");
        }
        u.setXm(u.getXm().trim());
        u.setSzdw(u.getSzdw().trim());
        if (StringUtils.isEmpty(u.getCurrentIdentity()))
        {
            u.setCurrentIdentity(PollConstants.IDENTITY_BEN);
        }
        if (StringUtils.isEmpty(u.getStatus()))
        {
            u.setStatus("0");
        }
        if (!PollConstants.IDENTITY_BEN.equals(u.getCurrentIdentity())
                && !PollConstants.IDENTITY_MID.equals(u.getCurrentIdentity())
                && !PollConstants.IDENTITY_LEADER.equals(u.getCurrentIdentity()))
        {
            throw new ServiceException("身份只能是 BEN/MID/LEADER");
        }
        if (!"0".equals(u.getStatus()) && !"1".equals(u.getStatus()))
        {
            throw new ServiceException("状态只能是 0（正常）或 1（停用）");
        }
    }

    /**
     * 补齐默认值并去空格：身份空按 BEN，状态空按 0。
     */
    private void normalize(PollUser u)
    {
        if (StringUtils.isEmpty(u.getGh()))
        {
            throw new ServiceException("工号不能为空");
        }
        if (StringUtils.isEmpty(u.getXm()))
        {
            throw new ServiceException("姓名不能为空");
        }
        if (StringUtils.isEmpty(u.getSzdw()))
        {
            throw new ServiceException("所在单位不能为空");
        }
        u.setGh(u.getGh().trim());
        u.setXm(u.getXm().trim());
        u.setSzdw(u.getSzdw().trim());
        if (StringUtils.isEmpty(u.getCurrentIdentity()))
        {
            u.setCurrentIdentity(PollConstants.IDENTITY_BEN);
        }
        if (StringUtils.isEmpty(u.getStatus()))
        {
            u.setStatus("0");
        }
        if (!PollConstants.IDENTITY_BEN.equals(u.getCurrentIdentity())
                && !PollConstants.IDENTITY_MID.equals(u.getCurrentIdentity())
                && !PollConstants.IDENTITY_LEADER.equals(u.getCurrentIdentity()))
        {
            throw new ServiceException("身份只能是 BEN/MID/LEADER");
        }
        if (!"0".equals(u.getStatus()) && !"1".equals(u.getStatus()))
        {
            throw new ServiceException("状态只能是 0（正常）或 1（停用）");
        }
    }
}
