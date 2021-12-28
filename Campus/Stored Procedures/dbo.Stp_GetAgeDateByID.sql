if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GetAgeDateByID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GetAgeDateByID]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		Stp_GetAgeDateByID
CAMPUS VERSION: 4.5
DATE CREATED:	07/09/2002
AUTHOR: 	Pradeep Kumar

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
07/09/2002	PK		Completely Changed the Logic
09/10/2002      kbeke           Added AgeFieldID = 17 - Product Plan End Date
********************************************************************************/
CREATE Procedure dbo.Stp_GetAgeDateByID
(
@EmployersID int, @PersonsID int, @ProductsID int, @OptionsID int, @EventDate smalldatetime, @EffDate smalldatetime, 
@AgeFieldID int, @ReturnDate smalldatetime output 
)
WITH ENCRYPTION
as

declare @HireDate smalldatetime
declare @DateofBirth smalldatetime
declare @NextYearPlanStartDate smalldatetime                                                                          
declare @CurrentYearPlanStartDate smalldatetime
Declare @ReferenceDate smalldatetime
Declare @RetirementDate smallDatetime

/** Temporary variables for the calculation of Age Difference **/

declare @TempYear varchar(10)
declare @TempMonth varchar(10)
declare @TempDay varchar(10)
declare @TempRefDate varchar(40)
declare @FinalDate smalldatetime
declare @TempDate smalldatetime

set nocount on
	select @DateofBirth = DateofBirth, @HireDate = HireDate , @RetirementDate = RetirementDate from Persons where PersonsID = @PersonsID
	--Select 'AgeFieldID',@AgeFieldID
	if (@AgeFieldID =  1 )
	   	begin
			/**	select 'EventDate', @EventDate**/
		Set @ReturnDate =  @EventDate 
		end
	if (@AgeFieldID = 2)  
		/** Case for the Person's HireDate **/
		begin
		Set @ReturnDate	= @HireDate
		end
	if (@AgeFieldID = 3)
		/** Case for the Person's CoverageBeginDate **/
	  	begin
		Set @Returndate = @EffDate 
		end
	if (@AgeFieldID =  4 )
		/** Case for the Person's CoverageChangeDate **/
	  	begin
		Set @Returndate = @EffDate 
		end
	if (@AgeFieldID =  5) 
		/** Case for the NextYearPlanStartDate for the particular employer **/
	  	begin
		select @Returndate = ProductPlanStartDate from NextYearProducts where ProductsID = @ProductsID 
		and EmployersID = @EmployersID
		end
	if (@AgeFieldID =  6)
		 /**Case for 1st of each year and the Year from the NextYearPlanStartDate for the Particular employer **/
	  	begin
		select @NextYearPlanStartDate = ProductPlanStartDate from NextYearProducts where ProductsID = @ProductsID 
		and EmployersID = @EmployersID
		set @TempYear = ltrim(str(datepart(yyyy,@NextYearPlanStartDate)))
		set @TempMonth = '1'
		set @TempDay = '1'
		set @TempRefDate = (@TempYear+'/'+@TempMonth+'/'+@TempDay)
		set @ReturnDate = convert(smalldatetime,@TempRefDate,101)
	  	end 
	If (@AgeFieldID =  7)
		/** Case for the date part the date of birth and the year part of the NextYearPlanStartDate for the particular Employer **/
	  	begin
		select @NextYearPlanStartDate = ProductPlanStartDate from NextYearProducts where ProductsID = @ProductsID 
		and EmployersID = @EmployersID
		set @TempYear = ltrim(str(datepart(yyyy,@NextYearPlanStartDate)))
		set @TempMonth = ltrim(str(datepart(mm,@DateofBirth)))
		set @TempDay = ltrim(str(datepart(dd,@DateofBirth)))
		set @TempRefDate = (@TempYear+'/'+@TempMonth+'/'+@TempDay)
		set @ReturnDate = convert(smalldatetime,@TempRefDate,101)
	  	end
	if (@AgeFieldID = 8)
		/** Case for the current System date **/
		begin
		set @ReturnDate = getdate()
	  	end
	 if (@AgeFieldID = 9)
		/** Case for Current Year Plan Start Date **/
	  	begin
		select @ReturnDate = ProductPlanStartDate from Products where ProductsID = @ProductsID 
		and EmployersID = @EmployersID
	  	end
	 if (@AgeFieldID = 10)
		/** Case for Date Of Birth**/
	  	begin
		Set @ReturnDate = @DateofBirth
	  	end
	 if (@AgeFieldID = 11)
		/** Case for Spouse Date Of Birth**/
	  	begin
		if (Select count(*) from Dependents where eeDependentRelationID = 2 and PersonsID = @PersonsID) > 0
			Begin
			select @ReturnDate = DateOfBirth from Dependents where eeDependentRelationID = 2 and PersonsID = @PersonsID
			End
		else
			Begin
			select @ReturnDate = DateOfBirth from Dependents where eeDependentRelationID = 8 and PersonsID = @PersonsID
			End
	  	end
	 if (@AgeFieldID = 12)
		/** Case for Retirement Date**/
	  	begin
		select @ReturnDate = @RetirementDate 
	  	end
         if (@AgeFieldID = 13)
                -- April 1 Current Plan Year
              	begin
					/* lsh 10/14/16 - QC 206760 - Replaced logic for determining year to use
						the current year if the month of the run date is >= 4 otherwise
						use the current year -1.  It was previously using the product plan start date year.
					*/
		--select @CurrentYearPlanStartDate = ProductPlanStartDate from Products where ProductsID = @ProductsID 
		--and EmployersID = @EmployersID
                --select @ReturnDate = '4/1/' + cast(datepart(year, @CurrentYearPlanStartDate) as varchar)

				declare @CurrentYear int

				select @CurrentYear = case
										when datepart(month,getdate()) >= 4
											then datepart(year,getdate())
										else
											datepart(year,getdate()) - 1
										end

                select @ReturnDate = '4/1/' + cast(@CurrentYear as varchar)
              	end
        if (@AgeFieldID = 14)
                --April 1 Next Plan Year
              	begin
		select @NextYearPlanStartDate = ProductPlanStartDate from NextYearProducts where ProductsID = @ProductsID 
		and EmployersID = @EmployersID
        	select @ReturnDate = '4/1/' + cast(datepart(year, @NextYearPlanStartDate) as varchar)
                end
        if (@AgeFieldID = 15)
                -- September 1 Current Plan Year 
                begin
		select @CurrentYearPlanStartDate = ProductPlanStartDate from Products where ProductsID = @ProductsID 
		and EmployersID = @EmployersID
                select @ReturnDate = '9/1/' + cast(datepart(year, @CurrentYearPlanStartDate) as varchar)
                end
        if (@AgeFieldID = 16)
        	--September 1 Next Plan Year
                begin
		select @NextYearPlanStartDate = ProductPlanStartDate from NextYearProducts where ProductsID = @ProductsID 
		and EmployersID = @EmployersID
                select @ReturnDate = '9/1/' + cast(datepart(year, @NextYearPlanStartDate) as varchar)
                end
        if (@AgeFieldID = 17)
                -- ProductPlan End Date
                begin
                    select @ReturnDate = ProductPlanEndDate from Products where ProductsID = @ProductsID
                end
        if (@AgeFieldID = 18)
        	--September 1 Next Plan Year
                begin
		select @ReturnDate = ProductPlanEndDate from NextYearProducts where ProductsID = @ProductsID 
		and EmployersID = @EmployersID
                end
        if (@AgeFieldID = 19)
        	--September 1 Next Plan Year
                begin
		select @ReturnDate = '12/31/' + cast(datepart(year, getdate()) as varchar)
                end


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Stp_GetAgeDateByID]  TO [eeCampus]
GO

