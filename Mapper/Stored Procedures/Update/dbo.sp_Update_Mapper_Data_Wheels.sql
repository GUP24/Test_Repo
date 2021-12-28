CREATE PROCEDURE stage.sp_Update_Mapper_Data_Wheels
								(
									@intEmployersID as int, 
									@intJobsID 		as int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			Created		12/15/2004

History:	Richard W Collins	Modified	TD #2830 (BAEDI) and ITG #70869
			Update logic for Salary2 = Salary1 / 12

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Wheels 22, 372
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 22
	SET @intJobsID 				= 372
*/
/*
-- TD #2830 
-- Removed since update registry key was not called prior to TD #2830

-- LocationChangeDate
-- Existing employees
UPDATE	PM
SET		[LocationChangeDate] 	= 	PC.[LocationChangeDate]
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON 	PC.[EmployersID] 			= 	PM.[CampusPersonsID]
										AND	PC.[PersonsID] 				= 	PM.[CampusPersonsID]
										AND	PM.[EmployersLocationID] 	!= 	PC.[EmployersLocationID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		PM.[CampusPersonsID] 	IS 	NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

*/
-- TD #2830
-- Set Salary2 = Salary1/12

UPDATE	PSV
SET		[Salary2Value] 	= 	ROUND( (ISNULL(PSV.[Salary1Value],0) / 12) ,0)
FROM	PersonSalaryValue50 AS PSV
WHERE	PSV.[mapJobsID] = 	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END
	
	
EXEC sp_br_RoundToWholeNumber @intEmployersID, @intJobsID, 'PersonSalaryValue50', 'Salary2Value'

	
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating LocationChangeDate.'
			WHEN 2 THEN 'Error There was a Problem Updating Salary2Value.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
