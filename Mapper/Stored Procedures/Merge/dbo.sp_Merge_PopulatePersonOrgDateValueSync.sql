CREATE PROCEDURE stage.sp_Merge_PopulatePersonOrgDateValueSync
								(
								@intEmployersID	as int, 
								@intJobsID 		as int,
								@intLogLoadID	as int
								)


AS


/******************************************************************
Purpose :   This stored procedure populate the PopulatePersonOrgDateValueSync table
			from PopulatePersonOrgDateValue50 table. PopulatePersonOrgDateValueSync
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
SET @varStoredProc = 'sp_Merge_PopulatePersonOrgDateValueSync'

/******************************************************************
	Insert records into PopulatePersonOrgDateValueSync
******************************************************************/

SET @varLogMsg = 'Insert into PopulatePersonOrgDateValueSync'

INSERT 	INTO PersonOrgDateValueSync
		(
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
--			RecordID,
			PersonsID,
			EmployersID,
			OrgDate1,
			OrgDate2,
			OrgDate3,
			OrgDate4,
			OrgDate5,
			EmployerKey,
			DataChangeDate,
			AuditLogonID,
			ChangeFlag		
		)
SELECT	
		DISTINCT
			POD.mapEmployersID,
			POD.mapJobsID,
			POD.mapFileLoadLogID,
--			RecordID,
			POD.CampusPersonsID,
			POD.EmployersID,
			POD.OrgDate1,
			POD.OrgDate2,
			POD.OrgDate3,
			POD.OrgDate4,
			POD.OrgDate5,
			POD.EmployerKey,
			POD.DataChangeDate,
			POD.AuditLogonID,
			POD.ChangeFlag		
FROM	PersonOrgDateValue50 AS POD	
		INNER JOIN Persons50 P
			ON 	POD.[mapJobsID]	=	P.[mapJobsID]
			AND POD.[PersonsID]	= 	P.[PersonsID]
			AND P.[ChangeFlag] <> 'E'
WHERE	POD.mapJobsID = @intJobsID
AND		(POD.ChangeFlag IN ('I', 'U'))
--AND		((P.ChangeFlag = 'S') OR P.ChangeFlag IS NULL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert into PopulatePersonOrgDateValueSync', 1, -1, @@ERROR


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem populating PopulatePersonOrgDateValueSync'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
