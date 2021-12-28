IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_PersonSalaryChanges]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_PersonSalaryChanges]
GO

SET QUOTED_IDENTIFIER  ON
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_PersonSalaryChanges
	@dtFromDate varchar(10),
	@dtToDate varchar(10),
	@iPersonsID int,
	@iProductsID int,
	@tiCYNYFlag tinyint,
	@iProcessType int = 0
AS


/**********************************************************************************************************************************************
	--ProcedureName	: stp_S_PersonSalaryChanges
		-- Purpose	: This procedure returns information whether the person's salary has changed between the given dates
						and if it has returns the old and new salary and also the salary to be used, in case there is no change in 
						Salary
		-- Notes	: EOI Cleanup
		-- Created By	: yogesh
		-- Created On	:  10/18/2004

		-- Modifications:
	
	Date			Name			Description
{ date modified}	{ developer name} { description of the modification, include TD#\spec ID if any}
2/7/2005		Subhash			ProcessType Flag included for Mannual Recalc	
3/25/2005		Subhash			Filter out the records whos Oldvalues records that were added prior (IS NULL) #3621
						and the change to consider SalaryValueID for eeCostFieldID in the where clause #3624
6/15/2005		yogesh			changed code in the NY logic to return the correct old salary piece.						
6/23/2005		yogesh			changed the order by clause on one of queries, processtypeflag = 1
**********************************************************************************************************************************************/

--Begin Test Code 
/**
	declare any input\output variables used to test this procedure

Declare	@dtFromDate smalldatetime,
		@dtToDate smalldatetime,
		@iPersonsID int,
		@iProductsID int,
		@tiCYNYFlag tinyint
	
**/
-- End Test Code


--Begin Variable Declaration
Declare @iSalaryTypesID int
Declare @iSalaryValueID int 
Declare @decsalaryValue decimal(18,2)
Declare @decOldSalary decimal(18,2)
Declare @decnewSalary decimal(18,2)
Declare @iRoundingSalaryRuleID int
Declare @decytdSalaryChange decimal(18,4)
Declare @icySalaryTypesID int
Declare @icySalaryValueID int 
Declare @icyRoundingSalaryRuleID int
Declare @ProductPlanStartDate smalldatetime
Declare @ProductPlanEndDate smalldatetime
--End Variable Declaration


-- Begin Variable Initialization
-- End Variable Initialization
BEGIN
	SET NOCOUNT ON

	if @tiCYNYFlag = 0
		Begin
			Select @iSalaryValueID = Case 	When (SalaryTypesID = 1) then 11
											When (SalaryTypesID = 2) then 12
											When (SalaryTypesID = 3) then 13
											When (SalaryTypesID = 4) then 14
											When (SalaryTypesID = 5) then 15
											When (SalaryTypesID = 6) then 16
											When (SalaryTypesID = 7) then 17
											Else 0
										End, @iSalaryTypesID = SalaryTypesID,
										@iRoundingSalaryRuleID  = RoundingSalaryRuleID,
					@ProductPlanStartDate = ProductPlanStartDate,
					@ProductPlanEndDate = ProductPlanEndDate
				from products 
					where productsID = @iProductsID

			If @iProcessType = 1
				Begin
					Select @decytdSalaryChange = sum(convert(decimal(18,2),NewValue)-convert(decimal(18,2),OldValue)) 
						from costprocessing
					Where 	PersonsID = @iPersonsID and 
							eeCostFieldID = @iSalaryValueID and
							datediff(dd,@ProductPlanStartDate,datachangedate)>=0 and datediff(dd,@ProductPlanEndDate,datachangedate) <=0
							
					-- There could be multiple salary changes that may have taken place over time.
					Select  top 1 @decoldSalary = OldValue
						from CostProcessing 
							Where 	personsID = @iPersonsID and 
									eeCostFieldID = @iSalaryValueID and 
									datediff(dd,@dtFromDate,datachangedate)>=0 and datediff(dd, @dtToDate,datachangedate) <=0 and
									OldValue Is Not NULL
							Order By datachangedate desc
							--Order By datachangedate asc

					Select  top 1 @decnewSalary = NewValue
						from CostProcessing 
							Where 	personsID = @iPersonsID and 
									eeCostFieldID = @iSalaryValueID and 
									datediff(dd,@dtFromDate,datachangedate)>=0 and datediff(dd, @dtToDate,datachangedate) <=0
							Order By datachangedate desc
				End
			Else
				Begin
					Select @decytdSalaryChange = sum(convert(decimal(18,2),NewValue)-convert(decimal(18,2),OldValue)) 
						from costprocessing
					Where 	PersonsID = @iPersonsID and 
							datediff(dd,@ProductPlanStartDate,ProcessDateTime)>=0 and datediff(dd,@ProductPlanEndDate,ProcessDateTime) <=0 and 
							eeCostFieldID = @iSalaryValueID and
							StatusFlag = 1
		
					-- There could be multiple salary changes that may have taken place over time.
					Select  top 1 @decoldSalary = OldValue, @decnewSalary = NewValue
						from CostProcessing 
							Where 	personsID = @iPersonsID and 
									eeCostFieldID = @iSalaryValueID and 
									datediff(dd,@dtFromDate,datachangedate)>=0 and datediff(dd, @dtToDate,datachangedate) <=0 and
									StatusFlag = 1 and
									OldValue IS NOT NULL
							Order By datachangedate desc
				End

			if @decoldSalary > 0
				Exec Stp_RoundingValue @decoldSalary,@iRoundingSalaryRuleID,@decoldSalary output 					
			if @decnewSalary > 0
				Exec Stp_RoundingValue @decnewSalary,@iRoundingSalaryRuleID,@decnewSalary output 	

		End
	Else
		Begin
			Select @iSalaryValueID = Case 	When (SalaryTypesID = 1) then 19
											When (SalaryTypesID = 2) then 20
											When (SalaryTypesID = 3) then 21
											When (SalaryTypesID = 4) then 22
											When (SalaryTypesID = 5) then 23
											When (SalaryTypesID = 6) then 24
											When (SalaryTypesID = 7) then 25
											Else 0
										End, @iSalaryTypesID = SalaryTypesID,
										@iRoundingSalaryRuleID  = RoundingSalaryRuleID

				from nextyearProducts 
					Where productsID  = @iProductsID
					
			Set @decytdSalaryChange = 0
			Set @decnewSalary = 0
			
			Select @icySalaryValueID = Case 	When (SalaryTypesID = 1) then 11
											When (SalaryTypesID = 2) then 12
											When (SalaryTypesID = 3) then 13
											When (SalaryTypesID = 4) then 14
											When (SalaryTypesID = 5) then 15
											When (SalaryTypesID = 6) then 16
											When (SalaryTypesID = 7) then 17
											Else 0
										End, @icySalaryTypesID = SalaryTypesID,
										@icyRoundingSalaryRuleID  = RoundingSalaryRuleID
			from products 
				where productsID = @iProductsID
			
			-- For Recalc and web as both are different
			If @iProcessType = 1
						Select top 1 @decOldSalary = OldValue from CostProcessing 
							Where 	PersonsID = @iPersonsID and 
									eeCostFieldID = @iSalaryValueID
						Order by CostProcessingRecordID Desc
			Else
				Exec STP_GetSalaryValueBySalaryType  @iPersonsID,@icySalaryTypesID,0,@decoldSalary output		
			
						
			if @decoldSalary > 0
				Exec Stp_RoundingValue @decoldSalary,@icyRoundingSalaryRuleID,@decoldSalary output 					

			
		End

	Exec STP_GetSalaryValueBySalaryType  @iPersonsID,@iSalaryTypesID,@tiCYNYFlag,@decsalaryValue output
	Exec Stp_RoundingValue @decsalaryValue,@iRoundingSalaryRuleID,@decsalaryValue output 					

	Select isnull(@decoldSalary,0) as OldSalary,isnull(@decnewSalary,0) as NewSalary,isnull(@decsalaryValue,0) as CurrentSalary,isnull(@decytdSalaryChange,0) as SalaryDiff
END

SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO