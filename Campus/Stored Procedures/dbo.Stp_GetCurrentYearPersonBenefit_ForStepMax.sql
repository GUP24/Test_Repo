SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GetCurrentYearPersonBenefit_ForStepMax]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GetCurrentYearPersonBenefit_ForStepMax]
GO

/*
Reviewed for Campus 4.0
Date : 01/31/2002
Author : Pradeep Kumat


3/9/2004	yogesh	added new fields for 5.5 to the select list
03/31/2004	Subhash		EventPersonCoverage record is returned for processing
*/

CREATE PROCEDURE dbo.Stp_GetCurrentYearPersonBenefit_ForStepMax (
 @vPersonsID int,
 @vProductsID int,
 @vEmployersID int,
 @veeEventsID int,
 @vEventdate smalldatetime,
 @vEffDate smalldatetime
)

AS

Declare @IsNewHire Int
exec dbo.Stp_IsNewHire @vPersonsID, @IsNewHire Output

-- in case the person is new hire only in CY do not consider him as NH in NY
if exists (Select * from nextyearproducts where productsid = @vProductsID and @vEffDate >= productPlanStartDate and @vEffDate <= productPlanEndDate) and @IsNewHire = 1
	Set @IsNewhire = 0

if Exists(Select * from EventPersonCoverage Where PersonsID = @vPersonsID and ProductsID = @vProductsID and EmployersID = @vEmployersID) OR 
	(Not Exists(Select * from EventPersonCoverage Where PersonsID = @vPersonsID and ProductsID = @vProductsID and EmployersID = @vEmployersID) AND @IsNewHire = 1) -- If NewHire
	Begin
	select  -1 AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, PCPName1, RatePer,
		PCPName2, PayPeriodCostPre,PayPeriodCostPost, TaxFlag, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, GoalAmount, Rate, eeEventID,EventDate,
		CoverageBegindate, CoverageChangeDate, CoverageEnddate, -1 as saveorder,VolumeAge,OriginalVolume from EventPersonCoverage Where PersonsID = @vPersonsID and 
		ProductsID = @vProductsID and EmployersID = @vEmployersID and DateDiff(day,CoverageChangeDate, @vEffDate) >=  0 and  
		(CoverageEndDate is null or dateDiff(day ,@vEffDate , CoverageEndDate ) > 0 ) 
	End
else
	Begin
	if (select count(*)from AppPersonCoverage Where PersonsID = @vPersonsID and ProductsID = @vProductsID and EmployersID = @vEmployersID and 
	    eeApprovalFlagID = 1 and DateDiff(day,CoverageChangeDate , @vEffDate  ) > =0 and (CoverageEndDate is null or dateDiff(day ,@vEffDate , CoverageEndDate ) > 0 ) and 
	    eeEventID <> @veeEventsID and datediff(day, Eventdate, @vEventdate) <> 0) > 0
		Begin
		select top 1 AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, PCPName1, RatePer,eeEventID,EventDate,
    			PCPName2, PayPeriodCostPre, PayPeriodCostPost, TaxFlag , MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, GoalAmount, Rate, CoverageBegindate, CoverageChangeDate, CoverageEnddate, 
    			SaveOrder,VolumeAge,OriginalVolume from AppPersonCoverage Where     PersonsID = @vPersonsID and ProductsID = @vProductsID and EmployersID = @vEmployersID 
			and eeApprovalFlagID = 1 and DateDiff(day,CoverageChangeDate , @vEffDate  ) > =0 and (CoverageEndDate is null or 
			dateDiff(day ,@vEffDate , CoverageEndDate ) > 0 ) and eeEventID <> @veeEventsID and datediff(day, Eventdate, @vEventdate) <> 0
			order by SaveOrder desc
	
		End
	else
		Begin
		select  -1 AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, PCPName1, RatePer,
    			PCPName2, PayPeriodCostPre,PayPeriodCostPost, TaxFlag, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, GoalAmount, Rate, eeEventID,EventDate,
			CoverageBegindate, CoverageChangeDate, CoverageEnddate, -1 as saveorder,VolumeAge,OriginalVolume from PersonCoverage Where PersonsID = @vPersonsID and 
			ProductsID = @vProductsID and EmployersID = @vEmployersID and DateDiff(day,CoverageChangeDate, @vEffDate) >=  0 and  
    			(CoverageEndDate is null or dateDiff(day ,@vEffDate , CoverageEndDate ) > 0 ) 
			--and eeEventID <> @veeEventsID and  datediff(day, Eventdate, @vEventdate) <> 0
		End
	End


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
