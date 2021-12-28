SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.RollOver_MovePersonsLevelCoverage    Script Date: 8/15/2006 9:22:21 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_MovePersonsLevelCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_MovePersonsLevelCoverage]
GO


/***********************************************************************************  
MODIFICATION HISTORY  
  
      
            If EffDate = 1/1/02, put in PC  
            If EffDate > 1/1/02, put in AppPC  
            Take PersonsID, EmpID, ProdID, see if matching exists in PC, AppPC, PendPC, if exists, use this PC,   
                else, generate new PC  
  
    05/29/2003    kbeke    v5.0  
      
***********************************************************************************/  
  
create procedure dbo.RollOver_MovePersonsLevelCoverage (  
    @NYPersonsCoverageID int,  
    @PersonsCoverageID int   
)  
  
as   
  
declare @status int,   
        @PersonsID int,   
        @EmployersID int,  
        @ProductsID int,   
        @CoverageChangeDate smalldatetime,  
        @AppPersonRecordID int,   
        @PlanStartDate smalldatetime,   
        @LevelFlag int  
  
set nocount on              
      
--BEGIN TRANSACTION  
  
    select @PlanStartDate = r.ProductPlanStartDate   
    from NextYearProducts r inner join NextYearPersonCoverage c on r.ProductsID = c.ProductsID  
    where c.PersonsCoverageID = @NYPersonsCoverageID  
  
    declare cPLC cursor for   
        select plc.LevelFlag, pc.CoverageChangeDate  
        from NextYearPersonsLevelCoverage plc inner join NextYearPersonCoverage pc on plc.PersonsCoverageID = pc.PersonsCOverageID   
        where pc.PersonsCoverageID = @NYPersonsCoverageID  
  
    open cPLC  
    fetch next from cPLC into @LevelFlag, @CoverageChangeDate  
    while @@fetch_status = 0  
        begin  
            if datediff(day, @CoverageChangeDate, @PlanStartDate) >= 0  
                begin    -- put in current   
  
                    if exists (select * from PersonsLevelCoverage where PersonsCoverageID = @PersonsCoverageID and LevelFlag = @LevelFlag )  
                        begin    --update  
                            update cy  
                            set EmployersID = ny.EmployersID,   
                                PersonsID = ny.PersonsID,   
                                OptionsLevelsID = ny.OptionsLevelsID,   
                                LevelFlag = ny.LevelFlag,   
                                LevelAmount = ny.LevelAmount,   
                                EmployerKey = ny.EmployerKey,   
                                DataChangeDate = ny.DataChangeDate,   
                                AuditLogonID = ny.AuditLogonID  
                            from NextYearPersonsLevelCoverage ny inner join PersonsLevelCoverage cy   
                                on ny.LevelFlag = cy.LevelFlag  
                            where ny.PersonsCoverageID = @NYPersonsCoverageID and ny.LevelFlag = @LevelFlag  
                                and cy.PersonsCoverageID = @PersonsCoverageID  
  
                        end  
                    else    -- insert  
                        begin  
                            insert into PersonsLevelCoverage (PersonsCoverageID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag, LevelAmount, EmployerKey,   
                                DataChangeDate, AuditLogonID)  
                            select @PersonsCoverageID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag, LevelAmount, EmployerKey,   
                                DataChangeDate, AuditLogonID  
                            from NextYearPersonsLevelCoverage   
                            where PersonsCoverageID = @NYPersonsCoverageID and LevelFlag = @LevelFlag  
                        end  
  
  
                end  
            else    -- put in appdepcoverage  
                begin  
                    select @AppPersonRecordID = AppPersonRecordID   
                    from AppPersonCoverage  
                    where PersonsCoverageID = @PersonsCoverageID and CoverageChangeDate = @CoverageChangeDate  
  
                    insert into AppPersonsLevelCoverage (PersonsCoverageID, AppPersonCoverageID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag,   
                        LevelAmount, EmployerKey, DataChangeDate, AuditLogonID)  
                    select @PersonsCoverageID, @AppPersonRecordID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag,   
                        LevelAmount, EmployerKey, DataChangeDate, AuditLogonID  
                    from NextYearPersonsLevelCoverage  
                    where PersonsCoverageID = @NYPersonsCoverageID and LevelFlag = @LevelFlag  
  
                end  
  
                select @status = @@error  
                if @status <> 0  
                    begin  
                        close cPLC  
                        deallocate cPLC  
  
                        --ROLLBACK TRANSACTION  
                        return (@status)  
                    end  
  
            fetch next from cPLC into @LevelFlag, @CoverageChangeDate  
        end  
    close cPLC  
    deallocate cPLC  
  
    select @status = @@error  
    if @status <> 0  
        begin  
            --ROLLBACK TRANSACTION  
            return @status  
        end  
  
    --COMMIT TRANSACTION  
    return (0)  
  
  




GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

