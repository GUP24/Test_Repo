CREATE PROCEDURE stage.sp_Merge_PopulatePersonSalaryValueSync
								(
								@intEmployersID	as int, 
								@intJobsID 		as int,
								@intLogLoadID	as int
								)


AS


/******************************************************************
Purpose :   This stored procedure populate the PopulatePersonSalaryValueSync table
			from PopulatePersonSalaryValue50 table. PopulatePersonSalaryValueSync
			will be used to mass merge demographic info into campus.
			

Inputs  :   @intEmployersID
			@intJobsID
		
Returns :   None

Authors	:	Gopala								04/21/2009		TD #3458

History:	
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varErrorSPName		varchar(100)
DECLARE @varLogMsg				varchar(200)

DECLARE @varStoredProc			varchar(200)
SET @varStoredProc = 'sp_Merge_PopulatePersonSalaryValueSync'

/******************************************************************
	Insert records into PopulatePersonSalaryValueSync
******************************************************************/

SET @varLogMsg = 'Insert into PopulatePersonSalaryValueSync'

INSERT 	INTO PersonSalaryValueSync
		(
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
--			RecordID,
			PersonsID,
			EmployersID,
			Salary1Value,
			Salary2Value,
			Salary3Value,
			Salary4Value,
			Salary5Value,
			Salary6Value,
			Salary7Value,
			EmployerKey,
			DataChangeDate,
			AuditLogonID,
			ChangeFlag
		)
SELECT	
		DISTINCT
			PSV.mapEmployersID,
			PSV.mapJobsID,
			PSV.mapFileLoadLogID,
--			RecordID,
			PSV.CampusPersonsID,
			PSV.EmployersID,
			PSV.Salary1Value,
			PSV.Salary2Value,
			PSV.Salary3Value,
			PSV.Salary4Value,
			PSV.Salary5Value,
			PSV.Salary6Value,
			PSV.Salary7Value,
			PSV.EmployerKey,
			PSV.DataChangeDate,
			PSV.AuditLogonID,
			PSV.ChangeFlag
FROM	PersonSalaryValue50 AS PSV	
		INNER JOIN Persons50 P
			ON 	PSV.[mapJobsID]	=	P.[mapJobsID]
			AND PSV.[PersonsID]	= 	P.[PersonsID]
			AND P.[ChangeFlag] <> 'E'
WHERE	PSV.mapJobsID = @intJobsID
AND		(PSV.ChangeFlag IN ('I', 'U'))
--AND		((P.ChangeFlag = 'S') OR P.ChangeFlag IS NULL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert into PopulatePersonSalaryValueSync', 1, -1, @@ERROR


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem populating PopulatePersonSalaryValueSync'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
