CREATE PROCEDURE stage.sp_Merge_PopulatePersonOrgValueSync
								(
								@intEmployersID	as int, 
								@intJobsID 		as int,
								@intLogLoadID	as int
								)


AS


/******************************************************************
Purpose :   This stored procedure populate the PopulatePersonOrgValueSync table
			from PopulatePersonOrgValue50 table. PopulatePersonOrgValueSync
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
SET @varStoredProc = 'sp_Merge_PopulatePersonOrgValueSync'

/******************************************************************
	Insert records into PopulatePersonOrgValueSync
******************************************************************/

SET @varLogMsg = 'Insert into PopulatePersonOrgValueSync'

INSERT 	INTO PersonOrgValueSync
		(
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
--			RecordID,
			PersonsID,
			EmployersID,
			OrgField1ID,
			OrgField2ID,
			OrgField3ID,
			OrgField4ID,
			OrgField5ID,
			OrgField6ID,
			OrgField7ID,
			OrgField8ID,
			OrgField9ID,
			EmployerKey,
			DataChangeDate,
			AuditLogonID,
			ChangeFlag
		)
SELECT	
		DISTINCT
			POV.mapEmployersID,
			POV.mapJobsID,
			POV.mapFileLoadLogID,
--			RecordID,
			POV.CampusPersonsID,
			POV.EmployersID,
			POV.OrgField1ID,
			POV.OrgField2ID,
			POV.OrgField3ID,
			POV.OrgField4ID,
			POV.OrgField5ID,
			POV.OrgField6ID,
			POV.OrgField7ID,
			POV.OrgField8ID,
			POV.OrgField9ID,
			POV.EmployerKey,
			POV.DataChangeDate,
			POV.AuditLogonID,
			POV.ChangeFlag
FROM	PersonOrgValue50 AS POV	
		INNER JOIN Persons50 P
			ON 	POV.[mapJobsID]	=	P.[mapJobsID]
			AND POV.[PersonsID]	= 	P.[PersonsID]
			AND P.[ChangeFlag] <> 'E'
WHERE	POV.mapJobsID = @intJobsID
AND		(POV.ChangeFlag IN ('I', 'U'))
--AND		((P.ChangeFlag = 'S') OR P.ChangeFlag IS NULL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert into PopulatePersonOrgValueSync', 1, -1, @@ERROR


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem populating PopulatePersonOrgValueSync'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
