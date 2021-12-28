if exists (SELECT * FROM sysobjects WHERE id = object_id(N'[dbo].[task_ICW_AssignNextYearDependentLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_ICW_AssignNextYearDependentLife]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure dbo.task_ICW_AssignNextYearDependentLife

AS

/***********************************************************************************
MODIFICATION HISTORY

    10/18/2002    kbeke    Custom Script to assign the dependent life automatic product to 
            Persons for ICW
    RULES:  For persons with dependents (any combination), give the default option.
            For all other persons, give the opt out option


exec ICW_stp_AssignDependentLife_NY
11/22/2006	Subhash		Changes made to get the location specific option in the query
***********************************************************************************/

SET NOCOUNT ON

DECLARE @intEmployersID int, @intProductsID int, @intOptOutOptionsID int, @intOptInOptionsID int
DECLARE @tblNYDepLife Table(
	PersonsID int, 
	eeClassID int, 
	HireDate smalldatetime, 
	LastTerminationDate smalldatetime, 
	OptionsID int)

SELECT @intEmployersID = 25
SELECT @intProductsID = ProductsID	FROM NextYearProducts 	WHERE EmployersID = @intEmployersID and EmployerKey = '17'
SELECT @intOptOutOptionsID = OptionsID 	FROM NextYearOptions 	WHERE EmployersID = @intEmployersID and ProductsID = @intProductsID and OptOutFlag = 1 and OptionTerminationAppFlag = 0
SELECT @intOptInOptionsID = OptionsID 	FROM NextYearOptions 	WHERE EmployersID = @intEmployersID and ProductsID = @intProductsID and EmployerKey = '1' and OptionTerminationAppFlag = 0

-- These are the people who are eligible for OptIn, and either have no coverage at all, or have the OptOutcoveage
INSERT 	INTO @tblNYDepLife (PersonsID, eeClassID, HireDate, LastTerminationDate, OptionsID)
SELECT 	DISTINCT p.PersonsID, p.eeClassID, p.HireDate, p.LastTerminationDate, 
	Case 	When p.EmployersLocationID in (116,117) Then (Select OptionsID from NextYearOptions Where EmployersID = @intEmployersID and ProductsID = @intProductsID and EmployerKey = '3' and OptionTerminationAppFlag = 0)
		Else (Select OptionsID from NextYearOptions Where EmployersID = @intEmployersID and ProductsID = @intProductsID and EmployerKey = '4' and OptionTerminationAppFlag = 0)
	End AS OptionsID
FROM	Persons p 
	INNER JOIN Dependents d ON p.PersonsID = d.PersonsID
        INNER JOIN eeDependentRelation edr ON d.eeDependentRelationID = edr.eeDependentRelationID 
	INNER JOIN OESchedules s on p.eeClassID = s.eeClassID and p.EmployersLocationID = s.EmployersLocationID and p.EmployersID = s.EmployersID
	INNER JOIN OEScheduleProducts sp on s.OESchedulesID = sp.OESchedulesID
	INNER JOIN NextYearProducts r on sp.ProductsID = r.ProductsID
	LEFT OUTER JOIN NextYearPersonCoverage pc ON p.PersonsID = pc.PersonsID
		AND pc.ProductsID = @intProductsID
		AND (pc.CoverageEndDate IS Null OR pc.CoverageEndDate >= getdate())
WHERE 	edr.RelationType IN (2,3,4,5) 
	AND d.IsBeneficiary IN (2,3)   
        AND p.EmployersID = @intEmployersID 
	AND p.eePersonStatusID IN (4,14)
	AND sp.ProductsID = @intProductsID
	AND datediff(day, s.BeginDate, getdate() ) >= 0    			-- OEBeginDate before today
	AND datediff(day, s.BeginDate, r.ProductPlanStartDate ) >= 0    	-- OEBeginDate before NextYearPlanStartDate
	AND datediff(day, getdate(), r.ProductPlanStartDate ) >= 0    		-- Today before NextYearPlanStartDate
        AND (pc.PersonsCoverageID IS Null 					
		OR (pc.OptionsID = @intOptOutOptionsID 
			AND (pc.CoverageEndDate IS Null OR pc.CoverageEndDate >= getdate())))

INSERT 	INTO @tblNYDepLife (PersonsID, eeClassID, HireDate, LastTerminationDate, OptionsID)
SELECT 	DISTINCT p.PersonsID, p.eeClassID, p.HireDate, p.LastTerminationDate, @intOptOutOptionsID 
FROM 	Persons p
	INNER JOIN OESchedules s on p.eeClassID = s.eeClassID and p.EmployersLocationID = s.EmployersLocationID and p.EmployersID = s.EmployersID
	INNER JOIN OEScheduleProducts sp on s.OESchedulesID = sp.OESchedulesID
	INNER JOIN NextYearProducts r on sp.ProductsID = r.ProductsID
	LEFT OUTER JOIN NextYearPersonCoverage pc ON p.PersonsID = pc.PersonsID 
		AND pc.ProductsID = @intProductsID
		AND (pc.CoverageEndDate IS Null OR pc.CoverageEndDate >= getdate())
	LEFT OUTER JOIN @tblNYDepLife t ON p.PersonsID = t.PersonsID
WHERE 	p.EmployersID = @intEmployersID 
	AND p.eePersonStatusID IN (4,14)
	AND t.PersonsID IS Null
	AND sp.ProductsID = @intProductsID
	AND datediff(day, s.BeginDate, getdate() ) >= 0    			-- OEBeginDate before today
	AND datediff(day, s.BeginDate, r.ProductPlanStartDate ) >= 0    	-- OEBeginDate before NextYearPlanStartDate
	AND datediff(day, getdate(), r.ProductPlanStartDate ) >= 0    		-- Today before NextYearPlanStartDate
        AND pc.PersonsCoverageID IS Null 

SELECT 	PersonsID, eeClassID, HireDate, LastTerminationDate, OptionsID, @intEmployersID AS EmployersID,
	@intProductsID AS ProductsID
FROM 	@tblNYDepLife


