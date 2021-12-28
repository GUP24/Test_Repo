if exists (SELECT * FROM sysobjects WHERE id = object_id(N'[dbo].[task_DI_AssignNextYearDependentLife]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_DI_AssignNextYearDependentLife]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure dbo.task_DI_AssignNextYearDependentLife

AS

/***********************************************************************************
MODIFICATION HISTORY

    02/21/2002    kbeke    Custom Script to assign the dependent life automatic product to 
            Persons for DI 
    RULES:  For persons with dependents (any combination), give the default option.
            For all other persons, give the opt out option

    06/21/2002    kbeke    If person has opt out but DepCount > 0, then it should be updated to Opt in. 
        Use Dependent.DataChangeDate as the EventDate for calculating new Effective date based on Waiting Rule = 
        1st of month following Event Date
    
    08/26/2002    kbeke    V4.5

    10/19/2002    kbeke    eeCoverageLevelsID should never be null

    04/03/2003    kbeke    v5.0

exec DI_stp_AssignNextYearDependentLife
***********************************************************************************/
SET NOCOUNT ON
-- Begin variable declaration section
DECLARE @intEmployersID int, @intProductsID int, @intOptOutOptionsID int, @intOptInOptionsID int
DECLARE @tblDI Table(
	PersonsID int, 
	eeClassID int, 
	HireDate smalldatetime, 
	LastTerminationDate smalldatetime, 
	OptionsID int)
-- End variable declaration section

-- Begin variable initilization section
SELECT @intEmployersID = EmployersID 	FROM Employers 		WHERE EmployerKey = '54'
SELECT @intProductsID = ProductsID 	FROM NextYearProducts 	WHERE EmployersID = @intEmployersID and EmployerKey = '6'
SELECT @intOptOutOptionsID = OptionsID 	FROM NextYearOptions 	WHERE EmployersID = @intEmployersID and ProductsID = @intProductsID and OptOutFlag = 1
SELECT @intOptInOptionsID = OptionsID 	FROM NextYearOptions 	WHERE EmployersID = @intEmployersID and ProductsID = @intProductsID and EmployerKey = '1'
-- End variable initilization section

-- These are the people who are eligible for OptIn, and either have no coverage at all, or have the OptOutcoveage
INSERT 	INTO @tblDI (PersonsID, eeClassID, HireDate, LastTerminationDate, OptionsID)
SELECT 	DISTINCT p.PersonsID, p.eeClassID, p.HireDate, p.LastTerminationDate, @intOptInOptionsID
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

INSERT 	INTO @tblDI (PersonsID, eeClassID, HireDate, LastTerminationDate, OptionsID)
SELECT 	DISTINCT p.PersonsID, p.eeClassID, p.HireDate, p.LastTerminationDate, @intOptOutOptionsID 
FROM 	Persons p
	LEFT OUTER JOIN NextYearPersonCoverage pc ON p.PersonsID = pc.PersonsID 
		AND pc.ProductsID = @intProductsID
		AND (pc.CoverageEndDate IS Null OR pc.CoverageEndDate >= getdate())
	LEFT OUTER JOIN @tblDI t ON p.PersonsID = t.PersonsID
WHERE 	p.EmployersID = @intEmployersID 
	AND p.eePersonStatusID IN (4,14)
	AND t.PersonsID IS Null
        AND pc.PersonsCoverageID IS Null 

SELECT 	PersonsID, eeClassID, HireDate, LastTerminationDate, OptionsID, @intEmployersID AS EmployersID,
	@intProductsID AS ProductsID
FROM 	@tblDI



GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

