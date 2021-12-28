CREATE   PROCEDURE stage.sp_Update_Mapper_Data_Ptek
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

Authors	:	Christopher Richards	

History:	
			Hung Bui				Modified	04/25/2003
			5.0
										
			Richard W Collins		Modified	12/27/2005
			Added code to set Class Date = Hire Date for rehires & new hires per TD #840

Notes:		

Sample:

exec 		sp_Update_Mapper_Data_Ptek 1,17
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID = 	1
	SET @intJobsID = 		17
*/

CREATE TABLE #tmp
	(
	PersonsID int
	)

INSERT INTO #tmp
SELECT	P.PersonsID
FROM	Persons50 P 
		INNER JOIN PersonsCampus PC ON P.CampusPersonsID = PC.PersonsID
WHERE	P.mapJobsID = @intJobsID
AND		(	P.eePersonStatusID != 14
		OR	PC.eePersonStatusID != 1	
		)

--Update the Salaries
UPDATE	PSV
SET		Salary2Value = PSVC.Salary2Value,
		Salary4Value = PSVC.Salary4Value
FROM	PersonSalaryValue50 PSV
		INNER JOIN PersonSalaryValueCampus PSVC ON PSV.CampusPersonsID = PSVC.PersonsID
		INNER JOIN #tmp T on PSV.PersonsID = T.PersonsID
WHERE		PSV.mapJobsID = @intJobsID

DROP TABLE #tmp


/*************************************
	TD #840	
	Class Date = Hire Date for Rehires / New Hires
*************************************/
UPDATE 	P  
SET  	ClassDate = HireDate  
FROM 	Persons50 AS P  
WHERE 	P.[mapJobsID] = @intJobsID  
AND  	
	(	
		P.[CampusPersonsID] IS Null			-- New Hire
			OR
		ISNULL(P.[ChangeFlag], '') = 'R'	-- Rehire  
	)

	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
