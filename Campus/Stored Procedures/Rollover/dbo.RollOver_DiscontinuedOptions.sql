SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.Rollover_DiscontinuedOptions    Script Date: 8/15/2006 9:22:22 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rollover_DiscontinuedOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rollover_DiscontinuedOptions]
GO



/***********************************************************************************  
MODIFICATION HISTORY  
  
    12/2/2002    kbeke    Set discontinued Options termination dates  
  
    11/11/2002    kbeke    v4.5  
    03/17/2003    kbeke    v5.0  
***********************************************************************************/  
  
  
  
create procedure Rollover_DiscontinuedOptions (  
    @OptionsID int,   
    @DiscontinuedDate smalldatetime  
)  
  
as   
  
    declare @status int, @FormulaValuesID int  
  
    select @status = 0  
  
  
            update Options  
            set OptionTerminationAppFlag = 1,   
                OptionTerminationDate = @DiscontinuedDate  
            where OptionsID = @OptionsID   
            and OptionTerminationAppFlag = 0  
  
            select @status = @@error  
            if @status <> 0   
                return (@status)  
  
            ---- Remove Eligibility -----------------  
            delete LockOutOptions where OptionsID = @OptionsID  
            select @status = @@error  
            if @status <> 0   
                return (@status)  
  
            delete EmployersStateOptions where OptionsID = @OptionsID  
            select @status = @@error  
            if @status <> 0   
                return (@status)  
  
            delete EmployersZipCodesOptions where OptionsID = @OptionsID  
            select @status = @@error  
            if @status <> 0   
                return (@status)  
  
            delete DefaultProductCoverage where DefaultOptionsID = @OptionsID  
            select @status = @@error  
            if @status <> 0  
                return (@status)  
  
            delete EmployersNegativesOptions where OptionsID = @OptionsID  
            select @status = @@error  
            if @status <> 0   
                return (@status)  
  
            delete EmployersLocationOptions where OptionsID = @OptionsID  
            select @status = @@error  
            if @status <> 0   
                return (@status)  
  
            delete ClassesOptions where OptionsID = @OptionsID  
            select @status = @@error  
            if @status <> 0   
                return (@status)  
  
            delete DependencyProducts where PrimaryOptionsID = @OptionsID or DependencyOptionsID = @OptionsID  
            select @status = @@error  
            if @status <> 0   
                return (@status)  
  
              
            ---- Remove Costs ----------------------  
            declare cFormVal cursor for   
                select FormulaValuesID from FormulaValues where eeTableKeysID = 2 and KeyValue = @OptionsID  
  
            open cFormVal  
            fetch next from cFormVal into @FormulaValuesID  
            while @@fetch_status = 0  
                begin  
  
                    delete FormulaValues where FormulaValuesID = @FormulaValuesID  
  
                    select @status = @@error  
                    if @status <> 0  
                        begin  
                            close cFormVal  
                            deallocate cFormVal  
  
                            return (@status)  
                        end  
  
                    delete FormulaValuesCosts where FormulaValuesID = @FormulaValuesID  
  
                    select @status = @@error  
                    if @status <> 0  
                        begin  
                            close cFormVal  
                            deallocate cFormVal  
  
                            return (@status)  
                        end  
  
                    fetch next from cFormVal into @FormulaValuesID  
                end  
            close cFormVal  
            deallocate cFormVal  
  
  
  
    return (@status)  
  
  
  
      
  
    


GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

