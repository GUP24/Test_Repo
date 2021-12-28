if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_NextYearPayroll]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_NextYearPayroll]
GO
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  11/19/2003
	Created By		:  Carlis Knight 
	Description		:  Next Year Payroll Report 

	Modification Date	:  
	Modified By		:  
	Description		:	
**/

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

Create Procedure Rpt_NextYearPayroll
	@employersID int,
	@locationID int,
	@adminID int,
	@employerGroupID int
WITH ENCRYPTION
AS

Declare @cmd varchar(4000)
Declare @locationOperator char(1) 

-- A locationID <= 0 indicates all locations - otherwise, pull only the specific location requested.
If @locationID <= 0
	Set @locationOperator = '>'
Else
	Set @locationOperator = '='

Set @cmd='Select SSN,p.EmployerKey,LastName +' +''','''+ '+ FirstName as EmployeeName,Description as Status,
	l.Name as Location,ClassName as Class,productName as Benefit,OptionName,coverageName as CoverageLevel,
	volume as CoverageAmount,GoalAmount,payPeriodCostPre+payPeriodCostPost as PayPeriodCost,nbOfPayChecks,
	coverageChangeDate as CoverageEffectiveDate,CoverageEndDate,coverageCostChangeDate as CostChangeDate, e.name,
	assignmentDate,terminationAssignmentDate,reportPageTitle
From nextYearPersonCoverage pc join (persons p join
	eePersonStatus ps on p.eePersonStatusID=ps.eePersonStatusID join
	employersLocation l on p.employersLocationID=l.employersLocationID join
	classes c on p.eeClassID=c.eeClassID and p.employersID=c.employersID join
	(nextYearSalaries nys join nextYearPayCycle pcy on nys.payCycleID=pcy.payCycleID)
		on p.personsID=nys.personsID) on pc.personsID=p.personsID join
	nextYearProducts pd on pc.productsID=pd.productsID join
	nextYearOptions o on pc.optionsID=o.optionsID left join
	nextYearOptionsCvgLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID and pc.employersID=ocl.employersID
		and pc.optionsID=ocl.optionsID join
	employers e on pc.employersID=e.employersID join
	empLocationAdmin ela ON ela.employersLocationID=l.employersLocationID join
	(reportsDescriptions rd join reports r on rd.reportsID=r.reportsID) on pc.employersID=rd.employersID
Where p.employersLocationID'+ ltrim(@locationOperator) + ltrim(@locationID) +' and 
	administrationID='+ ltrim(@adminID) +' and (terminationDate>='''+ ltrim(getDate()) + ''' 
	or terminationDate is null) and (pc.coverageEndDate > pd.productPlanStartDate or pc.coverageEndDate is null) 
	and reportFileName=''nextYearPayrollReport.rpt''
Union
Select SSN,p.EmployerKey,LastName +' +''','''+ '+ FirstName as EmployeeName,Description as Status,
	l.Name as Location,ClassName as Class,productName as Benefit,OptionName,coverageName as CoverageLevel,
	volume as CoverageAmount,GoalAmount,payPeriodCostPre+payPeriodCostPost as PayPeriodCost,nbOfPayChecks,
	coverageChangeDate as CoverageEffectiveDate,CoverageEndDate,coverageCostChangeDate as CostChangeDate, e.name,
	assignmentDate,terminationAssignmentDate,reportPageTitle
From nextYearPendingPersCoverage pc join (persons p join
	eePersonStatus ps on p.eePersonStatusID=ps.eePersonStatusID join
	employersLocation l on p.employersLocationID=l.employersLocationID join
	classes c on p.eeClassID=c.eeClassID and p.employersID=c.employersID join
	(nextYearSalaries nys join nextYearPayCycle pcy on nys.payCycleID=pcy.payCycleID)
		on p.personsID=nys.personsID) on pc.personsID=p.personsID join
	nextYearProducts pd on pc.productsID=pd.productsID join
	nextYearOptions o on pc.optionsID=o.optionsID left join
	nextYearOptionsCvgLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID and pc.employersID=ocl.employersID
		and pc.optionsID=ocl.optionsID join
	employers e on pc.employersID=e.employersID join
	empLocationAdmin ela ON ela.employersLocationID=l.employersLocationID join
	(reportsDescriptions rd join reports r on rd.reportsID=r.reportsID) on pc.employersID=rd.employersID
Where p.employersLocationID'+ ltrim(@locationOperator) + ltrim(@locationID) +' and 
	administrationID='+ ltrim(@adminID) +' and (terminationDate>='''+ ltrim(getDate()) + ''' 
	or terminationDate is null) and (pc.coverageEndDate > pd.productPlanStartDate or pc.coverageEndDate is null) 
	and reportFileName=''nextYearPayrollReport.rpt'' and eeApprovalFlagID=1
Order By location,SSN'

Exec(@cmd)


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
GRANT  EXECUTE  ON Rpt_NextYearPayroll  TO Campus_Reports

