SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.RollOver_MoveEmployersCustomizeMessage    Script Date: 8/15/2006 9:22:21 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_MoveEmployersCustomizeMessage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_MoveEmployersCustomizeMessage]
GO



/***********************************************************************************  
MODIFICATION HISTORY  
  
    11/26/2002    kbeke    EmployersCustomizeMessage table has in it all messages, for both CY & NY.   
        Need to copy NY Product messages into CY tables  
  
    12/2/2002     kbeke    after email conversations, requirements are as follows:  
        Rollover:   
If product is new in AE, move AE text to CY.   
If product text exists in both CY & NY, do nothing.   
If product text does not exist in CY (as may be case with some implementations who start w/ AE), move AE text to CY.   
   
After rollover is completed on releasetest (seems to be schedules ~1+ weeks before actual rollover on production), IM/AM is responsible for updating CY text as needed.   
As part of Rollover on Production, if needed, Message Text should be migrated to production  (I have a stored procedure which will update ALL message text from RT to Prod - this is the procedure which would be used, so IM/AM needs to be aware that all tex
t will be moved. This shouldn't be an issue, as that is how it currently works, and RT & Prod should never be so far out of synch that this would be an issue).     
   
As part of the AE cleanup that the rollover performs (deletes config of NY Products, Options, Costs, etc), the AE messages would be removed as well. This can be done as a separate step from the rollover (especially on RT), to give IM/AMs time to copy and 
paste messages from AE config to CY config where needed.  
  
  
exec RollOver_MoveEmployersCustomizeMessage 12, '8/1/2003'  
***********************************************************************************/  
  
  
  
create procedure dbo.RollOver_MoveEmployersCustomizeMessage (  
    @EmployersID int,   
    @PlanStartDate smalldatetime  
)  
  
as   
  
  
    declare @status int,   
        @ProductsID int,   
        @eeAspPageID int, @cy_eeAspPageID int,   
        @PersonsAdminFlag int  
  
set nocount on  
  
  
      
    declare cMess cursor for       
        select m.ProductsID, m.eeAspPageID, m.PersonsAdminFlag  
        from EmployersCustomizeMessage m inner join NextYearProducts p on m.ProductsID = p.ProductsID  
        where m.EmployersID = @EmployersID   
        and m.CurrentAEFlag = 1  
        and p.ProductPlanStartDate = @PlanStartDate  
  
    open cMess  
    fetch next from cMess into @ProductsID, @eeAspPageID, @PersonsAdminFlag  
    while @@fetch_status = 0  
        begin  
  
            select @cy_eeAspPageID = (case @eeAspPageID when 34 then 5  
                                                        when 35 then 33  
                                                        when 37 then 6  
                                                        when 38 then 36  
                                                        when 43 then 12  
                                                        when 44 then 42  
                                                        when 46 then 13  
                                                        when 47 then 45  
                                                        when 53 then 23  
                                                        when 54 then 52  
                                                        when 56 then 22  
                                                        when 57 then 55  
                                                        when 59 then 24  
                                                        when 60 then 58  
                                                        when 62 then 25  
                                                        when 63 then 61  
                                                        when 65 then 26  
                                                        when 66 then 64  
                                                        when 71 then 41  
                                                        when 72 then 70  
                                                        when 75 then 73  
                        when 76 then 74  
                                                        when 82 then 81  
                                                        when 84 then 83  
                                                        when 92 then 89  
                                                        when 93 then 91  
                                                        when 95 then 90  
                                                        when 96 then 94  
                                      end)  
  
            if (  ( (not exists (select * from Products where ProductsID = @ProductsID) )  
                or   
                 (not exists (select * from EmployersCustomizeMessage where ProductsID = @ProductsID and eeAspPageID = @cy_eeAspPageID) )  
                ) and @cy_eeAspPageID is not null )  
                begin  
                    select 'Gonna do ProductsID ' , @ProductsID, @eeAspPageID, @cy_eeAspPageID  
  
                    if (exists (select * from EmployersCustomizeMessage where ProductsID = @ProductsID and eeAspPageID = @cy_eeAspPageID) )  
                        begin  
                            select 'updateing'  
                            update ce  
                            set eeAspSectionName = ae.eeAspSectionName,   
                                eeFeaturesID = ae.eeFeaturesID,   
                                ProductsID = ae.ProductsID,  
                                BenDepFlag = ae.BenDepFlag,   
                                CurrentAEFlag = 0,   
                                PersonsAdminFlag = ae.PersonsAdminFlag,   
                                Message = ae.Message,   
                                EmployerKey = ae.EmployerKey,   
                                AuditLogonID = ae.AuditLogonID  
                            from EmployersCustomizeMessage ae inner join EmployersCustomizeMessage ce on ae.EmployersID = ce.EmployersID   
                                and ae.ProductsID = ce.ProductsID and ae.PersonsAdminFlag = ce.PersonsAdminFlag  
                            where ae.ProductsID = @ProductsID and ae.eeAspPageID = @eeAspPageID  
                                and ce.eeAspPageID = @cy_eeAspPageID  
  
                        end  
                    else  
                        begin  
                        select 'inserting'  
                            insert into EmployersCustomizeMessage (EmployersID, eeAspPageID, eeAspSectionID, eeAspSectionName, eeFeaturesID, ProductsID, BenDepFlag,   
                                CurrentAEFlag, PersonsAdminFlag, MEssage, EmployerKey, AuditLogonID)  
                            select EmployersID, @cy_eeAspPageID, eeAspSectionID, eeAspSectionName, eeFeaturesID, ProductsID, BenDepFlag,   
                                0, PersonsAdminFlag, MEssage, EmployerKey, AuditLogonID  
                            from EmployersCustomizeMessage   
                            where ProductsID = @ProductsID and eeAspPageID = @eeAspPageID  
                        end  
  
                end  
            else  
                select 'skipping ', @ProductsID, @eeAspPageID, @cy_eeasppageid  
  
  
            fetch next from cMess into @ProductsID, @eeAspPageID, @PersonsAdminFlag  
        end  
    close cMess  
    deallocate cMess  
      
  
  
  
  
    return (0)  
  
  
  
      
  
  
  
    




GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

