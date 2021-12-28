if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_CheckOptionGrandFatherEligable]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_CheckOptionGrandFatherEligable]
GO
/***********************************************************************************
Author : 	Simon Shortman
Date :		07/01/2002
DESCRIPTION	Check for grand father eligibility for Option based on Person. This store
		procedure works for current year and next year
MODIFICATION HISTORY
01/09/2003	Pradeep		Add Encryption Logic
07/12/2004	yogesh			Added logic to verify product grandfather process also.
***********************************************************************************/

create procedure [dbo].[stp_CheckOptionGrandFatherEligable] (
    @EmployersID    as int,
    @ProductsID     as int,
    @OptionsID      as int,
    @EffectiveDate  as smalldatetime,
    @ThisYear       as bit = 1,
    @IsEligable     as bit output

) 

AS

declare @OptionTerminationAppFlag tinyint,@OptionTerminationDate	smalldatetime,@GrandFatherOptionFlag tinyint
declare @GrandFatherProductFlag tinyint,@ProductTerminationAppFlag tinyint,@ProductTerminationDate smalldatetime

set @isEligable = 0 	

    if @ThisYear = 1 -- Current Year
    	begin
--		select @ProductTerminationAppFlag = ProductTerminationAppFlag,@ProductTerminationDate  = ProductTerminationDate,
--			@GrandFatherProductFlag = GrandFatherProductFlag from Products where ProductsID = @ProductsID

		select @OptionTerminationAppFlag    = OptionTerminationAppFlag,@OptionTerminationDate       = OptionTerminationDate,
		    @GrandFatherOptionFlag  = GrandFatherOptionFlag from Options where OptionsID     = @OptionsID
    	end 
    else -- Next year
    	begin
		select @ProductTerminationAppFlag = ProductTerminationAppFlag,@ProductTerminationDate  = ProductTerminationDate,
			@GrandFatherProductFlag = GrandFatherProductFlag from NextYearProducts where ProductsID = @ProductsID

		select @OptionTerminationAppFlag    = OptionTerminationAppFlag,@OptionTerminationDate       = OptionTerminationDate,
		    @GrandFatherOptionFlag  = GrandFatherOptionFlag from NextYearOptions where OptionsID     = @OptionsID
    	end

/**   if @ProductTerminationAppFlag = 1
   	begin
		if datediff(day, @ProductTerminationDate, @EffectiveDate) > 0
			begin
				if @GrandFatherProductFlag = 1
					set @isEligable = 1 -- Option is eligible due to Grand Father Options
			end
   	end
   Else
   	begin**/
		if @OptionTerminationAppFlag = 1
			begin
				if (datediff(day, @OptionTerminationDate, @EffectiveDate) > 0) 
					begin
						if @GrandFatherOptionFlag = 1
							set @isEligable = 1 -- Option is eligible due to Grand Father Options
					end
			end
		Else
			Begin
				if @OptionTerminationDate is null and @GrandFatherOptionFlag = 1
					Set @isEligable = 1 -- Option is eligible due to Grand Father Option but it is not terminated
			End
	--end
    
GO
