SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GetCurrentYearSelectedDisplayBenefit]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GetCurrentYearSelectedDisplayBenefit]
GO

CREATE PROCEDURE dbo.Stp_GetCurrentYearSelectedDisplayBenefit 
 @vPersonsID int,
 @vProductsID int,
 @vEmployersID int,
 @vEffDate smalldatetime
AS

set nocount on
Create Table #CurrSelOptn(RecordID INT, PersonsCoverageID INT, PersonsID INT, ProductsID INT, OptionsID INT, EmployersID INT, eeCoverageLevelsID INT,
			PayPeriodCostPre decimal(18,2), PayPeriodCostPost decimal(18,2), GoalAmount decimal(18,2), MonthlyCostPre decimal(18,2), MonthlyCostPost decimal(18,2), MonthlyPremium decimal(18,2),
			Volume decimal(18,2), Cost decimal(18,2), SaveOrder INT, AssignmentDate SMALLDATETIME, TableFlag INT, CoverageBeginDate smalldatetime)
Insert Into #CurrSelOptn
	select top 1 PendingPersRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID,
			PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, 
			Volume, Cost = Case TaxFlag When 1 Then PayPeriodCostPre Else PayPeriodCostPost End, -1, AssignmentDate, 3, CoverageBeginDate 
	from PendingPersCoverage 
	Where PersonsID = @vPersonsID and ProductsID = @vProductsID and EmployersID = @vEmployersID
	ORDER BY AssignmentDate Desc

Insert Into #CurrSelOptn
	select top 1 AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
		PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, 
		Volume, Cost = Case TaxFlag When 1 Then PayPeriodCostPre Else PayPeriodCostPost End, SaveOrder, AssignmentDate, 2, CoverageBeginDate 
	from AppPersonCoverage 
	Where PersonsID = @vPersonsID and ProductsID = @vProductsID and EmployersID = @vEmployersID
	ORDER BY AssignmentDate Desc

Insert Into #CurrSelOptn
	select  -1, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, 
		PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, 
		Volume, Cost = Case TaxFlag When 1 Then PayPeriodCostPre Else PayPeriodCostPost End, -1, AssignmentDate, 1, CoverageBeginDate 
	from PersonCoverage 
	Where PersonsID = @vPersonsID and ProductsID = @vProductsID and EmployersID = @vEmployersID
	ORDER BY AssignmentDate Desc

Select top 1 * from #CurrSelOptn ORDER BY AssignmentDate Desc, TableFlag Desc --When there is a pending and pc at the same assignment time, return pending

Drop table #CurrSelOptn

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
