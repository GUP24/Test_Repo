CREATE PROCEDURE stage.sp_Merge_PopulatePersonInfoValueSync
								(
								@intEmployersID	as int, 
								@intJobsID 		as int,
								@intLogLoadID	as int
								)


AS


/******************************************************************
Purpose :   This stored procedure populate the PersonInfoValueSync table
			from PersonInfoValue50 table. PersonsSync will be used to mass
			merge demographic info into campus.
			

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
SET @varStoredProc = 'sp_Merge_PopulatePersonInfoValueSync'

/******************************************************************
	Insert records into PersonInfoValueSync
******************************************************************/

SET @varLogMsg = 'Insert into PersonInfoValueSync'

INSERT 	INTO PersonInfoValueSync
		(
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
--			RecordID,
			PersonsID,
			EmployersID,
			InfoField1,
			InfoField2,
			InfoField3,
			InfoField4,
			InfoField5,
			InfoField6,
			InfoField7,
			InfoField8,
			EmployerKey,
			DataChangeDate,
			AuditLogonID,
			ChangeFlag		
		)
SELECT	
		DISTINCT
			PIV.mapEmployersID,
			PIV.mapJobsID,
			PIV.mapFileLoadLogID,
--			RecordID,
			PIV.CampusPersonsID,
			PIV.EmployersID,
			PIV.InfoField1,
			PIV.InfoField2,
			PIV.InfoField3,
			PIV.InfoField4,
			PIV.InfoField5,
			PIV.InfoField6,
			PIV.InfoField7,
			PIV.InfoField8,
			PIV.EmployerKey,
			PIV.DataChangeDate,
			PIV.AuditLogonID,
			PIV.ChangeFlag
FROM	PersonInfoValue50 AS PIV	
		INNER JOIN Persons50 P
			ON 	PIV.[mapJobsID]	=	P.[mapJobsID]
			AND PIV.[PersonsID]	= 	P.[PersonsID]
			AND P.[ChangeFlag] <> 'E'
WHERE	PIV.mapJobsID = @intJobsID
AND		(PIV.ChangeFlag IN ('I', 'U'))
--AND		((P.ChangeFlag = 'S') OR P.ChangeFlag IS NULL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert into PersonInfoValueSync', 1, -1, @@ERROR


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem populating PersonInfoValueSync'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
