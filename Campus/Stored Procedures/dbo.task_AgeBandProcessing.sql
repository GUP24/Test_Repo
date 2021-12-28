SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


Create Procedure Stage.task_AgeBandProcessing

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 3/24/2004
	Created By		: yogesh
	Description		: this scheduled job processes the costs for persons that have change their age band.

	Modification Date	: 7/19/2004
	Modified By		: yogesh
	Description		: products that have "Frozen Costs" set to yes should not be processed for cost\volume recalc

	Modification Date	: 5/16/2005
	Modified By		: yogesh
	Description		: Changed the New ID generation to the new code. Project 66-16
**/
SET NOCOUNT ON

DECLARE @tblAgeBandProcessing Table (
	CoverageID int,
	EmployersID int,
	PersonsID int,
	ProductsID int,
	OptionsID int,
	CoverageLevelsID int,
	AgeReduceRulesID int,
	Volume decimal(18,4),
	TableFlag tinyint,
	VolumeAge int,
	eeEventID int, 
	EventDate smalldatetime)
	
INSERT INTO @tblAgeBandProcessing(
	CoverageID,EmployersID,PersonsID,ProductsID,OptionsID,CoverageLevelsID,
	AgeReduceRulesID,Volume,TableFlag,VolumeAge,eeEventID,EventDate)
SELECT 	pc.PersonsCoverageID as CoverageID,pc.EmployersID,pc.PersonsID,pc.ProductsID,pc.OptionsID,pc.eeCoverageLevelsID,
	arr.AgeReduceRulesID,pc.Volume,1 as TableFlag,pc.VolumeAge,pc.eeEventID,pc.EventDate
FROM 	PersonCoverage pc 	
	INNER JOIN Persons p ON pc.PersonsID = p.PersonsID and pc.EmployersID = p.EmployersID
	INNER JOIN Products pr ON pc.ProductsID  = pr.ProductsID 
	INNER JOIN Options o ON pc.OptionsID = o.OptionsID
	INNER JOIN AgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
	INNER JOIN AgeReduceRules arr ON o.CostAgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
	INNER JOIN EmployersEvents ev ON pc.EmployersID = ev.EmployersID and ev.eeEventsID = 82
	INNER JOIN EmployersWaitingRule ewr ON ewr.ProductID = pc.ProductsID and ewr.eeEventID = 82
	LEFT OUTER JOIN Dependents d ON p.PersonsID = d.PersonsID and d.DependentOrder = 2
WHERE  	(convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 	= convert(varchar,''+ltrim(datepart(month,p.DateofBirth))+'/'+ltrim(datepart(dd,p.DateofBirth))+'/'+ltrim(datepart(year,getdate()))+'')  
		OR (pr.BaseDateforCostAgeCalculationID = 11 
			AND convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 	= convert(varchar,''+ltrim(datepart(month,d.DateofBirth))+'/'+ltrim(datepart(dd,d.DateofBirth))+'/'+ltrim(datepart(year,getdate()))+''))
	) 
	and pc.CoverageEndDate is NULL 
	and pr.eeproducttypeid in (3,4,5) 
	and apc.AgeCalculationFlag = 0
	and o.OptOutFlag != 1 
	and pr.FrozenCostFlag = 0
	and (apc.AgeField1ID in (7,8)  OR apc.AgeField2ID in (7,8) OR apc.AgeField3ID in (7,8)) -- only these configurations are allowed
	and pc.eeEventID != Case convert(varchar(10),pc.EventDate,101) When convert(varchar(10),getdate(),101) Then 56 Else 0 End		

INSERT INTO @tblAgeBandProcessing(
	CoverageID,EmployersID,PersonsID,ProductsID,OptionsID,CoverageLevelsID,
	AgeReduceRulesID,Volume,TableFlag,VolumeAge,eeEventID,EventDate)
SELECT 	pc.AppPersonRecordID as CoverageID,pc.EmployersID,pc.PersonsID,pc.ProductsID,pc.OptionsID,pc.eeCoverageLevelsID,
	arr.AgeReduceRulesID,pc.Volume,2 as TableFlag,pc.VolumeAge,pc.eeEventID,EventDate
FROM 	AppPersonCoverage pc 
	INNER JOIN Persons p ON pc.PersonsID = p.PersonsID and pc.EmployersID = p.EmployersID
	INNER JOIN Products pr ON pc.ProductsID  = pr.ProductsID 
	INNER JOIN Options o ON pc.OptionsID = o.OptionsID
	INNER JOIN AgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
	INNER JOIN AgeReduceRules arr ON o.CostAgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
	INNER JOIN EmployersEvents ev ON pc.EmployersID = ev.EmployersID and ev.eeEventsID = 82
	INNER JOIN EmployersWaitingRule ewr ON ewr.ProductID = pc.ProductsID and ewr.eeEventID = 82
	LEFT OUTER JOIN Dependents d ON p.PersonsID = d.PersonsID and d.DependentOrder = 2
WHERE  	(convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 	= convert(varchar,''+ltrim(datepart(month,p.DateofBirth))+'/'+ltrim(datepart(dd,p.DateofBirth))+'/'+ltrim(datepart(year,getdate()))+'')  
		OR (pr.BaseDateforCostAgeCalculationID = 11 
			AND convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 	= convert(varchar,''+ltrim(datepart(month,d.DateofBirth))+'/'+ltrim(datepart(dd,d.DateofBirth))+'/'+ltrim(datepart(year,getdate()))+''))
	) 
	and pc.CoverageEndDate is NULL 
	and pr.eeproducttypeid in (3,4,5) 
	and apc.AgeCalculationFlag = 0
	and o.OptOutFlag != 1 
	and pr.FrozenCostFlag = 0
	and (apc.AgeField1ID in (7,8)  OR apc.AgeField2ID in (7,8) OR apc.AgeField3ID in (7,8)) -- only these configurations are allowed
	and pc.eeEventID != Case convert(varchar(10),pc.EventDate,101) When convert(varchar(10),getdate(),101) Then 56 Else 0 End		

INSERT INTO @tblAgeBandProcessing(
	CoverageID,EmployersID,PersonsID,ProductsID,OptionsID,CoverageLevelsID,
	AgeReduceRulesID,Volume,TableFlag,VolumeAge,eeEventID,EventDate)
SELECT 	pc.PendingPersRecordID as CoverageID,pc.EmployersID,pc.PersonsID,pc.ProductsID,pc.OptionsID,pc.eeCoverageLevelsID,
	arr.AgeReduceRulesID,pc.Volume,3 as TableFlag,pc.VolumeAge,pc.eeEventID,EventDate
FROM 	PendingPersCoverage pc 
	INNER JOIN Persons p ON pc.PersonsID = p.PersonsID and pc.EmployersID = p.EmployersID
	INNER JOIN Products pr ON pc.ProductsID  = pr.ProductsID 
	INNER JOIN Options o ON pc.OptionsID = o.OptionsID
	INNER JOIN AgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
	INNER JOIN AgeReduceRules arr ON o.CostAgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
	INNER JOIN EmployersEvents ev ON pc.EmployersID = ev.EmployersID and ev.eeEventsID = 82
	INNER JOIN EmployersWaitingRule ewr ON ewr.ProductID = pc.ProductsID and ewr.eeEventID = 82
	LEFT OUTER JOIN Dependents d ON p.PersonsID = d.PersonsID and d.DependentOrder = 2
WHERE  	(convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 	= convert(varchar,''+ltrim(datepart(month,p.DateofBirth))+'/'+ltrim(datepart(dd,p.DateofBirth))+'/'+ltrim(datepart(year,getdate()))+'')  
		OR (pr.BaseDateforCostAgeCalculationID = 11 
			AND convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 	= convert(varchar,''+ltrim(datepart(month,d.DateofBirth))+'/'+ltrim(datepart(dd,d.DateofBirth))+'/'+ltrim(datepart(year,getdate()))+''))
	) 
	and pr.FrozenCostFlag = 0
	and pc.CoverageEndDate is NULL 
	and pr.eeproducttypeid in (3,4,5) 
	and apc.AgeCalculationFlag = 0
	and (apc.AgeField1ID in (7,8)  OR apc.AgeField2ID in (7,8) OR apc.AgeField3ID in (7,8)) -- only these configurations are allowed
	and pc.eeEventID != Case convert(varchar(10),pc.EventDate,101) When convert(varchar(10),getdate(),101) Then 56 Else 0 End		

INSERT INTO @tblAgeBandProcessing(
	CoverageID,EmployersID,PersonsID,ProductsID,OptionsID,CoverageLevelsID,
	AgeReduceRulesID,Volume,TableFlag,VolumeAge,eeEventID,EventDate)
SELECT 	pc.PersonsCoverageID as CoverageID,pc.EmployersID,pc.PersonsID,pc.ProductsID,pc.OptionsID,pc.eeCoverageLevelsID,
	arr.AgeReduceRulesID,pc.Volume,4 as TableFlag,pc.VolumeAge,pc.eeEventID,EventDate
FROM 	NextYearPersonCoverage pc 
	INNER JOIN Persons p ON pc.PersonsID = p.PersonsID and pc.EmployersID = p.EmployersID
	INNER JOIN NextYearProducts pr ON pc.ProductsID  = pr.ProductsID 
	INNER JOIN NextYearOptions o ON pc.OptionsID = o.OptionsID
	INNER JOIN NextYearAgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
	INNER JOIN AgeReduceRules arr ON o.CostAgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
	INNER JOIN EmployersEvents ev ON pc.EmployersID = ev.EmployersID and ev.eeEventsID = 82
	INNER JOIN NextYearEmployersWaitingRule ewr ON ewr.ProductID = pc.ProductsID and ewr.eeEventID = 82
	LEFT OUTER JOIN Dependents d ON p.PersonsID = d.PersonsID and d.DependentOrder = 2
WHERE  	(convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 	= convert(varchar,''+ltrim(datepart(month,p.DateofBirth))+'/'+ltrim(datepart(dd,p.DateofBirth))+'/'+ltrim(datepart(year,getdate()))+'')  
		OR (pr.BaseDateforCostAgeCalculationID = 11 
			AND convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 	= convert(varchar,''+ltrim(datepart(month,d.DateofBirth))+'/'+ltrim(datepart(dd,d.DateofBirth))+'/'+ltrim(datepart(year,getdate()))+''))
	) 
	and pc.CoverageEndDate is NULL 
	and pr.eeproducttypeid in (3,4,5) 
	and apc.AgeCalculationFlag = 0
	and o.OptOutFlag != 1  
	and pr.FrozenCostFlag = 0
	and (apc.AgeField1ID in (7,8)  OR apc.AgeField2ID in (7,8) OR apc.AgeField3ID in (7,8)) -- only these configurations are allowed
	and pc.eeEventID != Case convert(varchar(10),pc.EventDate,101) When convert(varchar(10),getdate(),101) Then 56 Else 0 End		

INSERT INTO @tblAgeBandProcessing(
	CoverageID,EmployersID,PersonsID,ProductsID,OptionsID,CoverageLevelsID,
	AgeReduceRulesID,Volume,TableFlag,VolumeAge,eeEventID,EventDate)
SELECT 	pc.PersonsCoverageID as CoverageID,pc.EmployersID,pc.PersonsID,pc.ProductsID,pc.OptionsID,pc.eeCoverageLevelsID,
	arr.AgeReduceRulesID,pc.Volume,5 as TableFlag,pc.VolumeAge,pc.eeEventID,EventDate
FROM 	NextYearPendingPersCoverage pc 
	INNER JOIN Persons p ON pc.PersonsID = p.PersonsID and pc.EmployersID = p.EmployersID
	INNER JOIN NextYearProducts pr ON pc.ProductsID  = pr.ProductsID 
	INNER JOIN NextYearOptions o ON pc.OptionsID = o.OptionsID
	INNER JOIN NextYearAgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
	INNER JOIN AgeReduceRules arr ON o.CostAgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
	INNER JOIN EmployersEvents ev ON pc.EmployersID = ev.EmployersID and ev.eeEventsID = 82
	INNER JOIN NextYearEmployersWaitingRule ewr ON ewr.ProductID = pc.ProductsID and ewr.eeEventID = 82
	LEFT OUTER JOIN Dependents d ON p.PersonsID = d.PersonsID and d.DependentOrder = 2
WHERE  	(convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 	= convert(varchar,''+ltrim(datepart(month,p.DateofBirth))+'/'+ltrim(datepart(dd,p.DateofBirth))+'/'+ltrim(datepart(year,getdate()))+'')  
		OR (pr.BaseDateforCostAgeCalculationID = 11 
			AND convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 	= convert(varchar,''+ltrim(datepart(month,d.DateofBirth))+'/'+ltrim(datepart(dd,d.DateofBirth))+'/'+ltrim(datepart(year,getdate()))+''))
	) 
	and pr.FrozenCostFlag = 0
	and pc.CoverageEndDate is NULL 
	and pr.eeproducttypeid in (3,4,5) 
	and apc.AgeCalculationFlag = 0
	and (apc.AgeField1ID in (7,8)  OR apc.AgeField2ID in (7,8) OR apc.AgeField3ID in (7,8)) -- only these configurations are allowed
	and pc.eeEventID != Case convert(varchar(10),pc.EventDate,101) When convert(varchar(10),getdate(),101) Then 56 Else 0 End		

SELECT 	CoverageID,EmployersID,PersonsID,ProductsID,OptionsID,CoverageLevelsID,
	AgeReduceRulesID,Volume,TableFlag,VolumeAge,eeEventID,EventDate
FROM	@tblAgeBandProcessing
ORDER BY ProductsID,OptionsID,PersonsID

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
