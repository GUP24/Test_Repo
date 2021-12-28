

   
if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_Main]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_Main]
GO


/***********************************************************************************
MODIFICATION HISTORY

    11/21/2001    kbeke    Main Procedure driving YearEnd RollOver process. 

    10/28/2002    kbeke    adding Employer section; 

    03/17/2003    kbeke    v5.0

***********************************************************************************/



create procedure dbo.RollOver_Main (
    @EmployersID int, 
    @PlanStartDate smalldatetime
) as


declare @errornum int,
        @Section varchar(20),
        @return int, 
        @DiscontinuedDate smalldatetime


SET NOCOUNT ON

    -- date no longer exists; needs to be done on product level - select @DiscontinuedDate = dateadd(day, -1, NextYearPlanStartDate) from Employers where EmployersID = @EmployersID

/***  2002  RollOver - The Archiving requirements haven't been fully defined
    This functionality will wait till next year to be completed ***/
/*    set @Section = 'Flush Census Data'
    exec @return = RollOver_FlushOldCoverages @EmployersID

    select @errornum = @@error

    if @errornum <> 0
        begin
            goto ErrorHandler
        end
***/

    select @DiscontinuedDate = dateadd(day, -1, @PlanStartDate)
    
    set @Section = 'Flush Products/Options Not Continued'
    exec @return = RollOver_DiscontinuedProductsOptions @EmployersID, @DiscontinuedDate
    select @return, 'Rollover_DiscontinuedProductsOptions '
    select @errornum = @@error

    if @errornum <> 0 or @return <> 0
        begin
            goto ErrorHandler
        end



    exec RollOver_DiscontinuedBenefits @EmployersID, @DiscontinuedDate 
    select @errornum = @@error
    select 'Rollover_DiscontinuedBenefits'
    
    if @errornum <> 0
        begin
            goto ErrorHandler
        end



    set @Section = 'Move Next Year Employer Info'
    exec @return = Rollover_MoveEmployer @EmployersID

    select @errornum = @@error

    if @errornum <> 0 or @return <> 0
        begin
            goto ErrorHandler
        end



    set @Section = 'Move Next Year Config'
    exec @return = RollOver_MoveConfig @EmployersID, @PlanStartDate

    select @errornum = @@error

    if @errornum <> 0 or @return <> 0
        begin
            goto ErrorHandler
        end

    
    set @Section = 'Move Next Year Census'
    exec @return = RollOver_MoveCensus @EmployersID, @PlanStartDate

    select @errornum = @@error

    if @errornum <> 0 or @return <> 0
        begin
            goto ErrorHandler
        end



    select 'Rollover Completed Without Error'
    

return


ErrorHandler:
    if @errornum <> 0 
        begin
            select 'Error: ' + cast(@errornum as varchar(50)) + ' in ' + @Section
        end
    else
        select 'Error: ' + cast(@return as varchar(50)) + ' in ' + @Section




GO
