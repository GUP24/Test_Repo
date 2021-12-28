CREATE PROCEDURE stage.sp_Update_Mapper_Data_Related_Partners
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		Created		03/14/2003	

History:	
			Hung Bui		Modified	04/25/2003
										5.0
			Hung Bui		Modified	06/18/2003
										Implemented section 6.2.3

Notes:		
			6.2.3	Related will populate Salary1 on the file and these values will be inserted into Salary 1 
					and Salary 2 in the CY and NY tables for New Hires and Rehires.  For existing employees 
					Salary 1 will be updated in CY and NY.  Salary 2 will be updated for existing employees 
					in CY and NY via ttweb request. Terminated employees will be dropped from the file one 
					month after their termination date
			6.2.4	For the existing employees, if the employees change class, 
					the Class Date will be set to File Date.  For new hires, 
					Class Date will be set to Hire Date (ABRA's Last Hire Date).
			6.2.5	For the existing employees, if the employees change Employers 
					Location Code, the Location Change Date will be set to File Date.  
					For new hires, Location Change Date will be set to Hire Date (ABRA's Last Hire Date).


			Richard W Collins	Modified	08/09/2004	Added clause to update class date only when Null
			
			Thuy Bui			05/24/2005	Set bad Email address of rehire or new hire to NULL
			
			Thuy Bui			02/13/2006	Related Partners Class Change Date
											-- Richard W Collins	08/09/2004
											-- AND		PM.[ClassDate] IS NULL
											
Sample:

exec 	sp_Update_Mapper_Data_Related_Partners 35, 337
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 35
	SET @intJobsID 				= 337
*/

-- New Hires
UPDATE	Sal
SET		[Salary2Value] = [Salary1Value]
FROM	PersonSalaryValue50 AS Sal
		INNER JOIN Persons50 AS P ON P.[PersonsID] = Sal.[PersonsID]
WHERE	Sal.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


-- Rehires
CREATE TABLE #tmp
	(
	PersonsID int
	)


INSERT INTO #tmp

SELECT	P.PersonsID
FROM	Persons50 P 
		INNER JOIN PersonsCampus PC ON P.[CampusPersonsID] = PC.[PersonsID]
WHERE	P.[mapJobsID] = @intJobsID
AND		(	
			P.[eePersonStatusID] 	!= 14 OR	
			PC.[eePersonStatusID] 	!= 1	
		)

--Update the Salaries
UPDATE	PSV
SET		[Salary2Value] = PSVC.[Salary2Value]
FROM	PersonSalaryValue50 PSV
		INNER JOIN PersonSalaryValueCampus PSVC ON PSV.[CampusPersonsID] = PSVC.[PersonsID]
		INNER JOIN #tmp T on PSV.[PersonsID] = T.[PersonsID]
WHERE	PSV.[mapJobsID] = @intJobsID

DROP TABLE #tmp


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


-- ClassDate
-- New hires
UPDATE	PM
SET		[ClassDate] = [HireDate]
FROM	Persons50 AS PM
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


-- Existing employees
UPDATE	PM
SET		[ClassDate] = GETDATE()
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON 	PC.[PersonsID] = PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		(PM.[eeClassID] != PC.[eeClassID])
-- Richard W Collins	08/09/2004
-- AND		PM.[ClassDate] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


-- LocationChangeDate
-- New hires
UPDATE	PM
SET		[LocationChangeDate] = [HireDate]
FROM	Persons50 AS PM
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


-- Existing employees
UPDATE	PM
SET		[LocationChangeDate] = GETDATE()
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON PC.[PersonsID] = PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NOT NULL
AND		(PM.[EmployersLocationID] != PC.[EmployersLocationID])


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


/******************************************************************
		Email address for rehire or new hire
*******************************************************************/
UPDATE	P
SET		[Email] = NULL
FROM	Persons50 AS P
WHERE	P.[mapJobsID] = @intJobsID
AND		(
			P.[CampusPersonsID] IS NULL OR
			P.[ChangeFlag] = 'R'
		)
AND 	NOT
		(
				CHARINDEX(CHAR(32), LTRIM(RTRIM([Email]))) = 0 											
		AND 	LEFT(LTRIM([Email]), 1) <> '@'
		AND 	RIGHT(RTRIM([Email]), 1) <> '.'
		AND 	CHARINDEX('.',[Email],CHARINDEX('@', [Email])) - CHARINDEX('@', [Email]) > 1 		
		AND 	LEN(LTRIM(RTRIM([Email]))) - LEN(REPLACE(LTRIM(RTRIM([Email])), '@', '')) = 1 		
		AND 	CHARINDEX('.', REVERSE(LTRIM(RTRIM([Email])))) >= 3 									
		AND 	(CHARINDEX('.@', [Email]) = 0 AND CHARINDEX('..', [Email]) = 0) 					
		)


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating Class Date for New Hires'
			WHEN 2 THEN 'Error There was a Problem Updating Class Date for Rehires'
			WHEN 3 THEN 'Error There was a Problem Deleting Class_Change_But_Class_Date_Is_Null records'
			WHEN 4 THEN 'Error There was a Problem Updating Class Date'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
