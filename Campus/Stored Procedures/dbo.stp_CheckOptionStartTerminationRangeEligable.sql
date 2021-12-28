
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_CheckOptionStartTerminationRangeEligable]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_CheckOptionStartTerminationRangeEligable]
GO
/***********************************************************************************
Author : 	Simon Shortman
Date :		07/01/2002
DESCRIPTION	Check for Option Termination eligibility for Option based on Person. This store
		procedure works for current year and next year
MODIFICATION HISTORY
01/09/2003	Pradeep		Add Encryption Logic
8/31/2004	YOGESH		fixed the grandfathering problem-- TD 1461 where grandfathered option had a termination date prior to the option.
							cleaned up the stored procedure.
***********************************************************************************/

create procedure [dbo].[stp_CheckOptionStartTerminationRangeEligable] (
    @EmployersID    as int,
    @ProductsID     as int,
    @OptionsID      as int,
    @EffectiveDate  as smalldatetime,
    @ThisYear       as bit = 1,
    @IsEligable     as bit output
) 

as

SET NOCOUNT ON

declare @OptionStartAppFlag         as tinyint
declare @OptionStartDate	        as smalldatetime
declare @OptionTerminationAppFlag	as tinyint
declare @OptionTerminationDate	as smalldatetime
declare @GrandFatherOptionFlag tinyint
 
set @isEligable = 1

BEGIN

    if @ThisYear = 1
        select 	@OptionStartAppFlag  = OptionStartAppFlag,@OptionStartDate = OptionStartDate,
            		@OptionTerminationAppFlag  = OptionTerminationAppFlag,@OptionTerminationDate  = OptionTerminationDate,
            		@GrandFatherOptionFlag = GrandFatherOptionFlag
        from Options
        where OptionsID     = @OptionsID
    else -- ****** CONDITION SHOULD BE PRESENT , CHECK FOR NEXT YEAR VALUE AND PUT IT HERE. *****
        select 	@OptionStartAppFlag  = OptionStartAppFlag,@OptionStartDate = OptionStartDate,
            		@OptionTerminationAppFlag  = OptionTerminationAppFlag,@OptionTerminationDate  = OptionTerminationDate,
            		@GrandFatherOptionFlag = GrandFatherOptionFlag
        from NextYearOptions
        where OptionsID     = @OptionsID

    
    
    if @OptionStartAppFlag = 1 and datediff(dd, @OptionStartDate, @EffectiveDate) < 0
    	begin
    		Set @IsEligable = 0
    		return
    	end
    
    if @OptionTerminationAppFlag = 1 and datediff(dd, @OptionTerminationDate, @EffectiveDate) > 0 and @GrandFatherOptionFlag = 0
    	begin
    		Set @IsEligable = 0
    	end

END
GO

