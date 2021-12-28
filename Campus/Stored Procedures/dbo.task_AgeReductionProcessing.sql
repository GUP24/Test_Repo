if exists (SELECT * FROM sysobjects WHERE id = object_id(N'[dbo].[task_AgeReductionProcessing]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_AgeReductionProcessing]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure dbo.task_AgeReductionProcessing

AS

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 2/3/2004
	Created By		: yogesh
	Description		: this scheduled job processes the Age Reduction for records, it will then log the original record for any auditing purposes.

	Modification Date	: 6/15/2004
	Modified By		: yogesh
	Description		: added the EventPersonCoverage table to the list

	Modification Date	: 7/19/2004
	Modified By		: yogesh
	Description		: products that have "Frozen Costs" set to yes should not be processed for cost\volume recalc
	
	Modification Date	: 5/16/2005
	Modified By		: yogesh
	Description		: New ID generation code project -- Project 66.16
	
	
**/
SET NOCOUNT ON

DECLARE @tblVolumeAgeProcessing Table (
	CoverageID int,
	EmployersID int,
	PersonsID int,
	ProductsID int,
	OptionsID int,
	CoverageLevelsID int,
	AgeReduceRulesID int,
	VolumeReductionFlag tinyint,
	RoundingRuleID int,
	OriginalVolume decimal(18,8), 
	Volume decimal(18,8),
	TableFlag tinyint,
	VolumeAge int)

BEGIN
	INSERT INTO @tblVolumeAgeProcessing(CoverageID,EmployersID,PersonsID,ProductsID,OptionsID,CoverageLevelsID,
		AgeReduceRulesID,VolumeReductionFlag,RoundingRuleID,OriginalVolume,Volume,TableFlag,VolumeAge)
	SELECT 	pc.PersonsCoverageID,pc.EmployersID,pc.PersonsID,pc.ProductsID,pc.OptionsID,pc.eeCoverageLevelsID,
		arr.AgeReduceRulesID,pr.VolumeReductionFlag,pr.RoundingReducedVolumeRuleID,pc.OriginalVolume,
		pc.Volume,1,pc.VolumeAge
	FROM 	PersonCoverage pc 
		INNER JOIN Persons p ON pc.PersonsID = p.PersonsID and pc.EmployersID = p.EmployersID
		INNER JOIN Products pr ON pc.ProductsID  = pr.ProductsID 
		INNER JOIN Options o ON pc.OptionsID = o.OptionsID
		INNER JOIN AgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
		INNER JOIN AgeReduceRules arr ON o.AgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
		INNER JOIN EmployersEvents ev ON ev.EmployersID = pc.EmployersID and ev.eeEventsID = 81
		INNER JOIN EmployersWaitingRule ewr ON ewr.ProductID = pc.ProductsID and ewr.eeEventID = 81
	WHERE  	(convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 		= convert(varchar,''+ltrim(datepart(month,DateofBirth))+'/'+ltrim(datepart(dd,DateofBirth))+'/'+ltrim(datepart(year,getdate()))+'')  
			OR pr.BaseDateforCostAgeCalculationID = 11 ) 
		AND pc.CoverageEndDate IS Null 
		AND pr.AgeReductionTimingFlag in (1,3) 
		AND pr.eeproducttypeid in (3,4,5) 
		AND apc.AgeCalculationFlag = 1 
		AND pr.FrozenCostFlag = 0
	
	INSERT INTO @tblVolumeAgeProcessing(CoverageID,EmployersID,PersonsID,ProductsID,OptionsID,CoverageLevelsID,
		AgeReduceRulesID,VolumeReductionFlag,RoundingRuleID,OriginalVolume,Volume,TableFlag,VolumeAge)
	SELECT 	pc.AppPersonRecordID,pc.EmployersID,pc.PersonsID,pc.ProductsID,pc.OptionsID,pc.eeCoverageLevelsID,
		arr.AgeReduceRulesID,pr.VolumeReductionFlag,pr.RoundingReducedVolumeRuleID,pc.OriginalVolume,
		pc.Volume,2,pc.VolumeAge
	FROM 	AppPersonCoverage pc 
		INNER JOIN Persons p ON pc.PersonsID = p.PersonsID and pc.EmployersID = p.EmployersID
		INNER JOIN Products pr ON pc.ProductsID  = pr.ProductsID 
		INNER JOIN Options o ON pc.OptionsID = o.OptionsID
		INNER JOIN AgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
		INNER JOIN AgeReduceRules arr ON o.AgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
		INNER JOIN EmployersEvents ev ON ev.EmployersID = pc.EmployersID and ev.eeEventsID = 81
		INNER JOIN EmployersWaitingRule ewr ON ewr.ProductID = pc.ProductsID and ewr.eeEventID = 81
	WHERE 	(convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 		= convert(varchar,''+ltrim(datepart(month,DateofBirth))+'/'+ltrim(datepart(dd,DateofBirth))+'/'+ltrim(datepart(year,getdate()))+'')  
			OR pr.BaseDateforCostAgeCalculationID = 11 ) 
		AND pc.CoverageEndDate IS Null 
		AND pr.AgeReductionTimingFlag in (1,3) 	
		AND pr.eeproducttypeid in (3,4,5) 
		AND apc.AgeCalculationFlag = 1  
		AND pr.FrozenCostFlag = 0
	
	INSERT INTO @tblVolumeAgeProcessing(CoverageID,EmployersID,PersonsID,ProductsID,OptionsID,CoverageLevelsID,
		AgeReduceRulesID,VolumeReductionFlag,RoundingRuleID,OriginalVolume,Volume,TableFlag,VolumeAge)
	SELECT 	pc.PendingPersRecordID,pc.EmployersID,pc.PersonsID,pc.ProductsID,pc.OptionsID,pc.eeCoverageLevelsID,
		arr.AgeReduceRulesID,pr.VolumeReductionFlag,pr.RoundingReducedVolumeRuleID,pc.OriginalVolume,
		pc.Volume,3,pc.VolumeAge
	FROM 	PendingPersCoverage pc 
		INNER JOIN Persons p ON pc.PersonsID = p.PersonsID and pc.EmployersID = p.EmployersID
		INNER JOIN Products pr ON pc.ProductsID  = pr.ProductsID 
		INNER JOIN Options o ON pc.OptionsID = o.OptionsID
		INNER JOIN AgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
		INNER JOIN AgeReduceRules arr ON o.AgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
		INNER JOIN EmployersEvents ev ON ev.EmployersID = pc.EmployersID and ev.eeEventsID = 81
		INNER JOIN EmployersWaitingRule ewr ON ewr.ProductID = pc.ProductsID and ewr.eeEventID = 81
	WHERE 	(convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 		= convert(varchar,''+ltrim(datepart(month,DateofBirth))+'/'+ltrim(datepart(dd,DateofBirth))+'/'+ltrim(datepart(year,getdate()))+'')  
			OR pr.BaseDateforCostAgeCalculationID  = 11 ) 
		AND pc.CoverageEndDate IS Null 
		AND pr.AgeReductionTimingFlag in (1,3) 
		AND pr.eeproducttypeid in (3,4,5) 
		AND apc.AgeCalculationFlag = 1 
		AND pr.FrozenCostFlag = 0
	
	INSERT INTO @tblVolumeAgeProcessing(CoverageID,EmployersID,PersonsID,ProductsID,OptionsID,CoverageLevelsID,
		AgeReduceRulesID,VolumeReductionFlag,RoundingRuleID,OriginalVolume,Volume,TableFlag,VolumeAge)
	SELECT 	pc.PersonsCoverageID,pc.EmployersID,pc.PersonsID,pc.ProductsID,pc.OptionsID,pc.eeCoverageLevelsID,
		arr.AgeReduceRulesID,pr.VolumeReductionFlag,pr.RoundingReducedVolumeRuleID,pc.OriginalVolume,
		pc.Volume,4,pc.VolumeAge
	FROM 	NextYearPersonCoverage pc 
		INNER JOIN Persons p ON pc.PersonsID = p.PersonsID and pc.EmployersID = p.EmployersID
		INNER JOIN NextYearProducts pr ON pc.ProductsID  = pr.ProductsID 
		INNER JOIN NextYearOptions o ON pc.OptionsID = o.OptionsID
		INNER JOIN NextYearAgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
		INNER JOIN AgeReduceRules arr ON o.AgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
		INNER JOIN EmployersEvents ev ON ev.EmployersID = pc.EmployersID and ev.eeEventsID = 81
		INNER JOIN NextYearEmployersWaitingRule ewr ON ewr.ProductID = pc.ProductsID and ewr.eeEventID = 81
	WHERE  	(convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 		= convert(varchar,''+ltrim(datepart(month,DateofBirth))+'/'+ltrim(datepart(dd,DateofBirth))+'/'+ltrim(datepart(year,getdate()))+'')  
			OR pr.BaseDateforCostAgeCalculationID = 11 ) 
		AND pc.CoverageEndDate IS Null 
		AND pr.AgeReductionTimingFlag in (1,2) 
		AND pr.eeproducttypeid in (3,4,5) 
		AND apc.AgeCalculationFlag = 1 
		AND pr.FrozenCostFlag = 0
	
	INSERT INTO @tblVolumeAgeProcessing(CoverageID,EmployersID,PersonsID,ProductsID,OptionsID,CoverageLevelsID,
		AgeReduceRulesID,VolumeReductionFlag,RoundingRuleID,OriginalVolume,Volume,TableFlag,VolumeAge)
	SELECT 	pc.PersonsCoverageID,pc.EmployersID,pc.PersonsID,pc.ProductsID,pc.OptionsID,pc.eeCoverageLevelsID,
		arr.AgeReduceRulesID,pr.VolumeReductionFlag,pr.RoundingReducedVolumeRuleID,pc.OriginalVolume,
		pc.Volume,5,pc.VolumeAge
	FROM 	NextYearPendingPersCoverage pc 
		INNER JOIN Persons p ON pc.PersonsID = p.PersonsID and pc.EmployersID = p.EmployersID
		INNER JOIN NextYearProducts pr ON pc.ProductsID  = pr.ProductsID 
		INNER JOIN NextYearOptions o ON pc.OptionsID = o.OptionsID
		INNER JOIN NextYearAgeEmpProductCarrier apc ON apc.ProductsID  = o.ProductsID and apc.CarriersID = o.CarriersID 
		INNER JOIN AgeReduceRules arr ON o.AgeReduceRuleID = arr.AgeReduceRulesID and o.ProductsID = arr.ProductsID
		INNER JOIN EmployersEvents ev ON ev.EmployersID = pc.EmployersID and ev.eeEventsID = 81
		INNER JOIN NextYearEmployersWaitingRule ewr ON ewr.ProductID = pc.ProductsID and ewr.eeEventID = 81
	WHERE 	(convert(varchar,''+ltrim(datepart(month,getdate()))+'/'+ltrim(datepart(dd,getdate()))+'/'+ltrim(datepart(year,getdate()))+'') 
	 		= convert(varchar,''+ltrim(datepart(month,DateofBirth))+'/'+ltrim(datepart(dd,DateofBirth))+'/'+ltrim(datepart(year,getdate()))+'')  
			OR pr.BaseDateforCostAgeCalculationID = 11 ) 
		AND pc.CoverageEndDate IS Null 	
		AND pr.AgeReductionTimingFlag in (1,2) 
		AND pr.eeproducttypeid in (3,4,5) 
		AND apc.AgeCalculationFlag = 1  
		AND pr.FrozenCostFlag = 0
	
	SELECT 	CoverageID,EmployersID,PersonsID,ProductsID,OptionsID,CoverageLevelsID,
		AgeReduceRulesID,VolumeReductionFlag,RoundingRuleID,OriginalVolume,Volume,TableFlag,VolumeAge
	FROM	@tblVolumeAgeProcessing
	ORDER BY ProductsID,OptionsID,PersonsID
	
END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
