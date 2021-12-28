--IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[DE_Terminations]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
--	DROP PROCEDURE [dbo].[DE_Terminations]
--GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

-- EXEC dba.StageToDBO

CREATE PROCEDURE STAGE.DE_Terminations
	@intEmployersID int,
	@intAdministrationID int,
	@dtFromDate smalldatetime,
	@dtToDate smalldatetime
AS


/**********************************************************************************************************************************************
--ProcedureName	: DE_Terminations
	-- Purpose	: This extract will provide a listing of Terminated Employees in a Terminated or Retired person status and having a Termination date within a specified range.
	-- Notes	: Release 7.33728
	-- Created By	: Carlis Knight
	-- Created On	: 6/6/2006

	-- Modifications:
	
	Date			Name			Description
	3/6/2009		Bobby Viall		TD#5985 Added UserName, LocationName, & DeathDate to the SELECT fields
											Added RetirementDate & DeathDate to the WHERE clause
											Added eePersonStatusID '2' to WHERE clause
**********************************************************************************************************************************************/

-- Begin Test Data
--	DECLARE @intEmployersID int,@intAdministrationID int,@dtFromDate smalldatetime,@dtToDate smalldatetime
--	SELECT @intEmployersID=68,@intAdministrationID=-99,@dtFromDate='3/1/2006',@dtToDate='3/15/2006'
-- End Test Data

SET NOCOUNT ON

SELECT	p.LastName as [Last Name],
		p.FirstName as [First Name],
		p.SSN as [EE SSN], 
		Convert(char,(p.DateofBirth),101) as [Birth Date], 
		g.GenderName as [Gender],
		p.UserName as [User Name],
		p.Address as [Address Line 1], 
		p.Address2 as [Address Line 2], 
		p.City, 
		p.State, 
		p.Zip,
		c.ClassName as [Class Name],
		el.[Name] as [Location Name], 
		ps.Description as [Person Status],
--		Convert(char,(p.LeaveOfAbsenceDate),101) as [Leave of Absence Date],
		Convert(char,(p.RetirementDate),101) as [Retirement Date], 
		Convert(char,(p.TerminationDate),101) as [Termination Date],
		Convert(char,(p.DeathDate),101) as [Death Date]
FROM 	Persons p
INNER JOIN Classes c 
	ON	p.eeClassID			= c.eeClassID 
	AND p.employersID		= c.employersID
INNER JOIN eePersonStatus ps 
	ON	p.eePersonStatusID	= PS.eePersonStatusID 
INNER JOIN eeGender g 
	ON	p.eeGenderID		= G.eeGenderID
INNER JOIN (EmployersLocation el 
	INNER JOIN EmpLocationAdmin ela 
		ON el.EmployersLocationID	= ela.EmployersLocationID)
	ON	el.EmployersLocationID		= p.EmployersLocationID
	AND	el.LocationFlag				= 0
WHERE 	p.employersID				= @intEmployersID
 	AND p.eePersonStatusID			IN (1,2,3,5,6,9,13,15,16)
 	AND (p.TerminationDate			BETWEEN @dtFromDate AND @dtToDate 
		OR	p.RetirementDate		BETWEEN @dtFromDate AND @dtToDate 
--		OR	p.LeaveOfAbsenceDate	BETWEEN @dtFromDate AND @dtToDate 
		OR	p.DeathDate				BETWEEN @dtFromDate AND @dtToDate)
	AND ela.AdministrationID		= @intAdministrationID
ORDER BY p.LastName, p.FirstName, p.TerminationDate

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
	