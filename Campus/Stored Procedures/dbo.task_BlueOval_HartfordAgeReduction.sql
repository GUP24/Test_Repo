SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[task_BlueOval_HartfordAgeReduction]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_BlueOval_HartfordAgeReduction]
GO


CREATE PROCEDURE dbo.task_BlueOval_HartfordAgeReduction 
    
AS
/******************************************************************
Purpose :   Hartford Age reduction follows rules that are not satisfied by campus functionality. 
    Each night, for Blue Oval companies, we will find all persons whose Hartford product election 
    was changed in the previous day, and if they are over 65, we will reduce their volume. 

    Campus will calculate unreduced volume, and store that. This unreduced volume needs to be reduced, and 
    costs recalculated. 

    Need to search for all Hartford products, that have an age rule set up with BaffCode = 27. The age rule will 
    be linked to product (AgeReduceRules.ProductsID), but individual options will not be linked to the age rules (Options.AgeReduceRulesID). 

    Need to search tables PersonCoverage, AppPersonCoverage, NextYearPersonCoverage

Inputs  :   None
		
Returns :   None



MODIFICATION
    04/30/2003    kbeke    create
    03/08/2004    kbeke    ttweb 6143 - wasn't calculating ny values, because table flag was wrong
*******************************************************************/
SET NOCOUNT ON

-- Begin variable declaration section
DECLARE @tblFBO Table(
	PersonsID int, 
	EmployersID int, 
	PersonsCoverageID int, 
	ProductsID int, 
	OptionsID int, 
	AgeReduceRulesID int, 
     	eeEventID int, 
	EventDate smalldatetime, 
	CoverageChangeDate smalldatetime, 
	TaxBasis int,
	TableFlag tinyint)
-- End variable declaration section

INSERT INTO @tblFBO
SELECT 	p.PersonsID, p.EmployersID, pc.PersonsCoverageID, pc.ProductsID, pc.OptionsID, ar.AgeReduceRulesID, 
    	pc.eeEventID, pc.EventDate, pc.CoverageChangeDate, r.TaxBasis, 1
FROM 	Employers e 
	INNER JOIN Persons p on e.EmployersID = p.EmployersID
	INNER JOIN PersonCoverage pc on p.PersonsID = pc.PersonsID
	INNER JOIN Products r on pc.ProductsID = r.ProductsID
	INNER JOIN Options o on pc.OptionsID = o.OptionsID and o.OptOutFlag = 0
	INNER JOIN AgeReduceRules ar on pc.ProductsID = ar.ProductsID and ar.EmployerKey = '27'
WHERE 	e.GroupEmployerID = 5 
	and o.CarriersID = 3 -- CarriersID = 3 == Hartford
    	and datediff(year, p.DateOfBirth, getdate()) > 60
    	and datediff(day, pc.DataChangeDate, getdate()) in (0, 1)
        
INSERT INTO @tblFBO
SELECT 	p.PersonsID, p.EmployersID, pc.AppPersonRecordID, pc.ProductsID, pc.OptionsID, ar.AgeReduceRulesID, 
    	pc.eeEventID, pc.EventDate, pc.CoverageChangeDate, r.TaxBasis, 2
FROM 	Employers e 
	INNER JOIN Persons p on e.EmployersID = p.EmployersID
	INNER JOIN AppPersonCoverage pc on p.PersonsID = pc.PersonsID
	INNER JOIN Products r on pc.ProductsID = r.ProductsID
	INNER JOIN Options o on pc.OptionsID = o.OptionsID and o.OptOutFlag = 0
	INNER JOIN AgeReduceRules ar on pc.ProductsID = ar.ProductsID and ar.EmployerKey = '27'
WHERE 	e.GroupEmployerID = 5 
	and o.CarriersID = 3 -- CarriersID = 3 == Hartford
    	and datediff(year, p.DateOfBirth, getdate()) > 60
    	and datediff(day, pc.DataChangeDate, getdate()) in (0, 1)
        
INSERT INTO @tblFBO
SELECT 	p.PersonsID, p.EmployersID, pc.PersonsCoverageID, pc.ProductsID, pc.OptionsID, ar.AgeReduceRulesID, 
    	pc.eeEventID, pc.EventDate, pc.CoverageChangeDate, r.TaxBasis, 3
FROM 	Employers e 
	INNER JOIN Persons p on e.EmployersID = p.EmployersID
	INNER JOIN NextYearPersonCoverage pc on p.PersonsID = pc.PersonsID
	INNER JOIN NextYearProducts r on pc.ProductsID = r.ProductsID
	INNER JOIN NextYearOptions o on pc.OptionsID = o.OptionsID and o.OptOutFlag = 0
	INNER JOIN AgeReduceRules ar on pc.ProductsID = ar.ProductsID and ar.EmployerKey = '27'
WHERE 	e.GroupEmployerID = 5 and o.CarriersID = 3 -- CarriersID = 3 == Hartford
    	and datediff(year, p.DateOfBirth, getdate()) > 60
    	and datediff(day, pc.DataChangeDate, getdate()) in (0, 1)

SELECT 	PersonsID, EmployersID, PersonsCoverageID, ProductsID, OptionsID, AgeReduceRulesID, 
	eeEventID, EventDate, CoverageChangeDate, TaxBasis, TableFlag
FROM	@tblFBO

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

