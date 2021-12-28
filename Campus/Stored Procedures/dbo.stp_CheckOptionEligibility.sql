
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_CheckOptionEligibility]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_CheckOptionEligibility]
GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR: this procedure will check for either one or all options within the product
CAMPUS VERSION: 6.6
DATE CREATED:	 5/31/2005
AUTHOR: 	yogesh
DESCRIPTION	will do all eligibility checks for either one option or all options within a product
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
9/20/2005	yogesh				changed the nvarchar variable value to 50
12/1/2005	yogesh				Removed the product eligibility check and replaced it by only a product salary 
								eligibility check since the product eligibility check was causing the benefits
								to be termed in case the effective date was beyond the plan end date even if the 
								ee was eligible for this benefit. TD 5217
5/4/2006	subhash		replacement option checks included TD 5287/5914					
********************************************************************************/
CREATE PROCEDURE dbo.stp_CheckOptionEligibility
	@EmployersID int,
	@PersonsID int,
	@ProductsID int,
	@OptionsID int,
	@EventID int = 0,
	@EventDate smalldatetime = null,
	@EffectiveDate smalldatetime = Null,
	@ProcessFlag tinyint = 0 ,  --0 -- CY 1 -- NY
	@ProcessEligibilityFlag tinyint = 0,
	@IsEligible tinyint output,
	@IneligibilityConditionFlag tinyint output

AS
/**
IneligibilityConditionFlag
	 = 1 -- Class 
	 = 2 -- Home Zip 
	 = 3 -- Home State
	 = 4 -- Work Zip
	 = 5 -- Work State
	 = 6 -- Location
	 = 7 -- Option not effective
	 = 8 -- Option terminated
	 = 9 -- Salary
	 = 10 -- Product salary ineligible
ProcessEligibilityFlag
	= 0 -- All Eligibility
	= 1 -- Address Change Eligibility
	= 2 -- Location Change Eligibility
	= 3 -- Salary Change Eligibility
	= 4 -- Class Change Eligibility
**/
SET NOCOUNT ON

-- Variable Declaration
Declare	@EmployersLocationID int, @HomeState int,@HomeZip char(5), @WorkState int, @WorkZip char(5),
		@OverrideEligibilityFlag tinyint,@OverrideState int,@OverrideZip char(5),
		@eeClassID int,@HomeZipEligibilityType tinyint, @WorkZipEligibilityType tinyint,
		@LocationEligibilityType tinyint, @OptionTerminationAppFlag tinyint,
		@OptionTerminationDate  smalldatetime,@GrandFatherOptionFlag  tinyint,
		@SalaryEligibilityFlag tinyint,@SalaryMinCheckFlag tinyint,
		@SalaryEligibilityMinAmount decimal(18,4),@SalaryEligibilityMinProcessFlag tinyint,
		@SalaryMaxCheckFlag  tinyint,@SalaryEligibilityMaxAmount decimal(18,4),
		@SalaryEligibilityMaxProcessFlag tinyint,@OptionStartAppFlag  tinyint,
		@OptionStartDate smalldatetime,@Operator varchar(5),@MinConditionMet bit,
		@MaxConditionMet bit,@query nvarchar(2000),@paramdef nvarchar(1000),
		@PersonSalary decimal(18,4),@SalaryTypesID int, @RegOptionsID int, @ClsCng int

-- End Declaration

BEGIN
	-- Check Product Eligibility
	If @ProcessFlag = 0
		Begin
			--Exec stp_ProductEligible @PersonsID,@EmployersID,@ProductsID,@EventID,@EventDate,2,@IsEligible Output
			EXEC stp_SalaryEligable @PersonsID, @ProductsID, 2, @IsEligible OUTPUT
			
			Select @SalaryTypesID = SalaryTypesID from Products Where ProductsID = @ProductsID
		End
	Else If @ProcessFlag = 1
		Begin
			--Exec stp_ProductEligible @PersonsID,@EmployersID,@ProductsID,@EventID,@EventDate,1,@IsEligible Output
			EXEC stp_SalaryEligable @PersonsID, @ProductsID, 1, @IsEligible OUTPUT
			
			Select @SalaryTypesID = SalaryTypesID from NextYearProducts Where ProductsID = @ProductsID
		End
	--select 'stp_CheckOptionEligibility:', '@IsEligible', @IsEligible
	If @IsEligible = 0
		Begin
			Set @IneligibilityConditionFlag = 10
			return
		End
	Else
		Begin
			If @SalaryTypesID > 0
				Exec STP_GetSalaryValueBySalaryType @PersonsID,@SalaryTypesID,@ProcessFlag,@PersonSalary Output
			Else
				Set @PersonSalary = 0
		End


-- Basic Person Information
	Select 	@EmployersLocationID = p.EmployersLocationID , @HomeState = ees.eeStatesID,@HomeZip = left(p.Zip,5),@WorkState = ees1.eeStatesID, @WorkZip = left(el.Zip,5),
			@OverrideEligibilityFlag = p.OverrideEligibilityFlag,@OverrideState = ees2.eeStatesID, @OverrideZip = left(p.OverrideZip,5),
			@eeClassID = p.eeClassID
	from persons p 
		INNER JOIN (	EmployersLocation el 
				INNER JOIN eeStates ees1 ON el.State = ees1.State) ON p.EmployersLocationID = el.EmployersLocationID
		INNER JOIN eeStates ees ON p.State = ees.State
		LEFT OUTER JOIN eeStates ees2 ON p.OverrideState = ees2.State		
	Where p.PersonsID = @PersonsID
	
	If @ProcessFlag = 0
--	select * from options where 0=1
		Select 	@HomeZipEligibilityType = HomeZipEligibiltyType, @WorkZipEligibilityType = WorkZipEligibilityType,
				@LocationEligibilityType = LocationZipEligibilityType, @OptionTerminationAppFlag    = OptionTerminationAppFlag,
				@OptionTerminationDate  = OptionTerminationDate,@GrandFatherOptionFlag  = GrandFatherOptionFlag,
				@SalaryEligibilityFlag = SalaryEligibilityFlag,@SalaryMinCheckFlag  = SalaryMinCheckFlag,
				@SalaryEligibilityMinAmount = SalaryEligibilityMinAmount,@SalaryEligibilityMinProcessFlag = SalaryEligibilityMinProcessFlag,
				@SalaryMaxCheckFlag  = SalaryMaxCheckFlag,@SalaryEligibilityMaxAmount  = SalaryEligibilityMaxAmount,
				@SalaryEligibilityMaxProcessFlag = SalaryEligibilityMaxProcessFlag,
				@OptionStartAppFlag  = OptionStartAppFlag,@OptionStartDate = OptionStartDate
		From 	Options Where OptionsID = @OptionsID
	Else If @ProcessFlag = 1
		Select 	@HomeZipEligibilityType = HomeZipEligibiltyType, @WorkZipEligibilityType = WorkZipEligibilityType,
				@LocationEligibilityType = LocationZipEligibilityType, @OptionTerminationAppFlag    = OptionTerminationAppFlag,
				@OptionTerminationDate  = OptionTerminationDate,@GrandFatherOptionFlag  = GrandFatherOptionFlag,
				@SalaryEligibilityFlag = SalaryEligibilityFlag,@SalaryMinCheckFlag  = SalaryMinCheckFlag,
				@SalaryEligibilityMinAmount = SalaryEligibilityMinAmount,@SalaryEligibilityMinProcessFlag = SalaryEligibilityMinProcessFlag,
				@SalaryMaxCheckFlag  = SalaryMaxCheckFlag,@SalaryEligibilityMaxAmount  = SalaryEligibilityMaxAmount,
				@SalaryEligibilityMaxProcessFlag = SalaryEligibilityMaxProcessFlag,
				@OptionStartAppFlag  = OptionStartAppFlag,@OptionStartDate = OptionStartDate
		from NextYearOptions Where OptionsID = @OptionsID
		


	if @OptionStartAppFlag = 1 and datediff(dd, @OptionStartDate, @EffectiveDate) < 0
		begin
			-- Person not eligible for option as option not yet started	
			Set @IsEligible = 0
			Set @IneligibilityConditionFlag = 7
			return
		end

	if @OptionTerminationAppFlag = 1 and datediff(day, @OptionTerminationDate, @EffectiveDate) > 0 and @GrandFatherOptionFlag = 0
		begin
			--Option is not  eligible due to Grand Father Options and Termination
			Set @IsEligible = 0
			Set @IneligibilityConditionFlag = 8
			return
		end

	If (@ProcessEligibilityFlag in (0,4))			
		Begin
			If @ProcessFlag = 0
				Begin
					If NOT EXISTS 	(Select * 
							from 	ClassesOptions clo 
							Where 	clo.eeClassID = @eeClassID and 
											OptionsID = @OptionsID)
						Begin
							-- Check for the replacement option
							Select top 1 @RegOptionsID = OptionsID from EmployersNegativesOptions --multiple replacement options are an incorrect configuration
								Where NegativeOptionsID = @OptionsID And EmployersID = @EmployersID And ProductsID = @ProductsID
							
							If @RegOptionsID IS NOT NULL
							Begin
								Select @ClsCng = CASE 	When @EventID = 22 Then 1
											When @EventID = 67 Then (select count(*) from PersonProfileProcessing where PersonsID = @PersonsID and eeEventsID = 22 and ProcessFlag = 0)
											Else 0
										 END
								If NOT EXISTS (Select * from ClassesOptions Where eeClassID = @eeClassID and OptionsID = @RegOptionsID) AND
									@ClsCng > 0
								Begin
									-- Person Not Eligible due to Class
									Set @IsEligible = 0
									Set @IneligibilityConditionFlag = 1
									return
								End
							End
							Else
							Begin
								-- Person Not Eligible due to Class
								Set @IsEligible = 0
								Set @IneligibilityConditionFlag = 1
								return
							End
						End
				End
			Else If @ProcessFlag = 1
				Begin
					If NOT EXISTS 	(Select * 
							from 	NextYearClassesOptions clo 
							Where 	clo.eeClassID = @eeClassID and 
									OptionsID = @OptionsID)
						Begin
							-- Check for the replacement option
							Select top 1 @RegOptionsID = OptionsID from NextYearEmpNegOptions
								Where NegativeOptionsID = @OptionsID And EmployersID = @EmployersID And ProductsID = @ProductsID

							If @RegOptionsID IS NOT NULL
							Begin
								Select @ClsCng = CASE 	When @EventID = 22 Then 1
											When @EventID = 67 Then (select count(*) from PersonProfileProcessing where PersonsID = @PersonsID and eeEventsID = 22 and ProcessFlag = 0)
											Else 0
										 END
								If NOT EXISTS (Select * from NextYearClassesOptions Where eeClassID = @eeClassID and OptionsID = @RegOptionsID) AND
									@ClsCng > 0
								Begin
									-- Person Not Eligible due to Class
									Set @IsEligible = 0
									Set @IneligibilityConditionFlag = 1
									return
								End
								
							End
							Else
							Begin
								-- Person Not Eligible due to Class
								Set @IsEligible = 0
								Set @IneligibilityConditionFlag = 1
								return
							End
						End
				End
		End
	
	If (@ProcessEligibilityFlag in (0,2))			
		Begin
			If @ProcessFlag = 0
				Begin
					if @LocationEligibilityType = 1 -- LocationEligibility for Person's work location
						Begin
							If NOT EXISTS	(Select *
												from	EmployersLocationOptions 
												Where 	EmployersLocationID = @EmployersLocationID and 
														OptionsID = @OptionsID
											)
								Begin
									-- Person not eligible because of Work Location
									Set @IsEligible = 0
									Set @IneligibilityConditionFlag = 6
									return

								End
						End
				End
			Else If @ProcessFlag = 1
				Begin
					if @LocationEligibilityType = 1 -- LocationEligibility for Person's work location
						Begin
							If NOT EXISTS	(Select *
												from	NextYearEmpLocationOptions 
												Where 	EmployersLocationID = @EmployersLocationID and 
														OptionsID = @OptionsID
											)
								Begin
									-- Person not eligible because of Work Location
									Set @IsEligible = 0
									Set @IneligibilityConditionFlag = 6
									return

								End
						End
				End
		End

	If (@ProcessEligibilityFlag in (0,1))			
		Begin
			If @HomeZipEligibilityType = 1 -- Zip Code Eligibility for Person
				Begin
					If @ProcessFlag = 0
						Begin
							if NOT EXISTS	(Select * 
									from	EmployersZipCodesOptions ezco
									Where 	ezco.OptionsID = @OptionsID and ezco.HomeWorkFlag = 0 and 
											(	(ezco.EmployersZipCodes = @HomeZip) OR 
												(ezco.EmployersZipCodes = @OverrideZip and @OverrideEligibilityFlag = 1)
											)
									)
								Begin
									-- Person Not Eligible due to Home Zip Code
									Set @IsEligible = 0
									Set @IneligibilityConditionFlag = 2
									return
								End
						End
					Else If @ProcessFlag = 1
						Begin
							if NOT EXISTS	(Select * 
									from	NextYearEmpZipCodesOpts ezco
									Where 	ezco.OptionsID = @OptionsID and ezco.HomeWorkFlag = 0 and 
											(	(ezco.EmployersZipCodes = @HomeZip) OR 
												(ezco.EmployersZipCodes = @OverrideZip and @OverrideEligibilityFlag = 1)
											)
									)
								Begin
									-- Person Not Eligible due to Home Zip Code
									Set @IsEligible = 0
									Set @IneligibilityConditionFlag = 2
									return
								End
						End
				End

			If @HomeZipEligibilityType = 2 -- State Eligibility for Person
				Begin
					If @ProcessFlag = 0
						Begin
							If NOT EXISTS	(Select *
									from	EmployersStateOptions eso 
									Where eso.OptionsID = @OptionsID and eso.HomeWorkFlag = 0 and
											(	(eso.eeStatesID = @HomeState) OR 
												(eso.eeStatesID = @OverrideState and @OverrideEligibilityFlag = 1)
											)
									)
								Begin
									-- Person not eligible because of Home State
									Set @IsEligible = 0
									Set @IneligibilityConditionFlag = 3
									return
								End
						End
					Else If @ProcessFlag = 1
						Begin
							If NOT EXISTS	(Select *
									from	NextYearEmpStateOpts eso 
									Where eso.OptionsID = @OptionsID and eso.HomeWorkFlag = 0 and
											(	(eso.eeStatesID = @HomeState) OR 
												(eso.eeStatesID = @OverrideState and @OverrideEligibilityFlag = 1)
											)
									)
								Begin
									-- Person not eligible because of Home State
									Set @IsEligible = 0
									Set @IneligibilityConditionFlag = 3
									return
								End
						End
						
				End

			If @WorkZipEligibilityType = 1 -- Zip Code Eligibility for Person's Work Location
				Begin
					If @ProcessFlag = 0
						Begin
							if NOT EXISTS	(Select * 
									from	EmployersZipCodesOptions ezco
									Where 	ezco.OptionsID = @OptionsID and ezco.HomeWorkFlag = 1 and 
											(	(ezco.EmployersZipCodes = @WorkZip) OR 
												(ezco.EmployersZipCodes = @OverrideZip and @OverrideEligibilityFlag = 1)
											)
									)
								Begin
									-- Person Not Eligible due to Work Zip Code
									Set @IsEligible = 0
									Set @IneligibilityConditionFlag = 4
									return
								End
						End
					Else If @ProcessFlag = 1
						Begin
							if NOT EXISTS	(Select * 
									from	NextYearEmpZipCodesOpts ezco
									Where 	ezco.OptionsID = @OptionsID and ezco.HomeWorkFlag = 1 and 
											(	(ezco.EmployersZipCodes = @WorkZip) OR 
												(ezco.EmployersZipCodes = @OverrideZip and @OverrideEligibilityFlag = 1)
											)
									)
								Begin
									-- Person Not Eligible due to Work Zip Code
									Set @IsEligible = 0
									Set @IneligibilityConditionFlag = 4
									return
								End
						End
				End

			If @WorkZipEligibilityType = 2 -- State Eligibility for Person's Work State
				Begin
					If @ProcessFlag = 0
						Begin
							If NOT EXISTS	(Select *
									from	EmployersStateOptions eso 
									Where eso.OptionsID = @OptionsID and eso.HomeWorkFlag = 1 and
											(	(eso.eeStatesID = @WorkState) OR 
												(eso.eeStatesID = @OverrideState and @OverrideEligibilityFlag = 1)
											)
									)

								Begin
									-- Person not eligible because of Work State
									Set @IsEligible = 0
									Set @IneligibilityConditionFlag = 5
									return
								End
						End
					Else If @ProcessFlag = 1
						Begin
							If NOT EXISTS	(Select *
									from	NextYearEmpStateOpts eso 
									Where eso.OptionsID = @OptionsID and eso.HomeWorkFlag = 1 and
											(	(eso.eeStatesID = @WorkState) OR 
												(eso.eeStatesID = @OverrideState and @OverrideEligibilityFlag = 1)
											)
									)

								Begin
									-- Person not eligible because of Work State
									Set @IsEligible = 0
									Set @IneligibilityConditionFlag = 5
									return
								End
						End
				End
		End


	If (@ProcessEligibilityFlag in (0,3))			
		Begin
			If @SalaryEligibilityFlag > 0
				Begin
					if @SalaryMinCheckFlag = 1 
						begin
							select @Operator = 
							(case @SalaryEligibilityMinProcessFlag
							    when 1 then '<' 
							    when 2 then '>' 
							    when 3 then '>=' 
							    when 4 then '<='
							    when 5 then '=' 
							    when 6 then '<>' 
							end)

							set @MinConditionMet = 0

							set @query = N''+'if ' + convert(nvarchar(50),@PersonSalary) + ' ' + @Operator + ' ' + convert(nvarchar(50),@SalaryEligibilityMinAmount) + char(13) + ' set @MinConditionMet = 1'
							set @paramdef = N''+'@MinConditionMet bit OUTPUT '
							exec sp_executesql @query, @paramdef, @MinConditionMet output
						end


					if @SalaryMaxCheckFlag = 1 
						begin
							select @Operator = 
							(case @SalaryEligibilityMaxProcessFlag
							    when 1 then '<' 
							    when 2 then '>' 
							    when 3 then '>=' 
							    when 4 then '<='
							    when 5 then '=' 
							    when 6 then '<>' 
							end)

							set @MaxConditionMet = 0

							set @query = N''+'if ' + convert(nvarchar(50),@PersonSalary) + ' ' + @Operator + ' ' + convert(nvarchar(50),@SalaryEligibilityMaxAmount) + char(13) + ' set @MaxConditionMet = 1'
							set @paramdef = N''+'@MaxConditionMet bit OUTPUT '
							exec sp_executesql @query, @paramdef, @MaxConditionMet output
						end

					if (@SalaryMinCheckFlag = 1 and @MinConditionMet = 0) OR (@SalaryMaxCheckFlag = 1 and @MaxConditionMet = 0)
						Begin
							-- Person not eligible due to salary
							Set @IsEligible = 0
							Set @IneligibilityConditionFlag = 9
							return
						End
				End
		End
		
		
END

GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
