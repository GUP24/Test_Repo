CREATE procedure stage.sp_dt_Out_GetCampusCOBRATables_66 
	(
		@intEmployersId 	int,
		@intJobsId 			int,
		@intFileLoadLogID 	int,
		@intGetSent			int = 0
	)
	
AS
/******************************************************************
Purpose :   	This Proc will 
Inputs  :   	@intEmployersId 	int,
			    @intJobsId 			int,
			    @intFileLoadLogID 	int,
			    @intGetSent			int = 0
			    
			    @intGetSent should = 0 or 1
Returns :   	None
Authors	:		Christopher Richards	5/14/2002
History:		Nathan Johnson			7/16/2004	Removed "WITH ENCRYPTION".
				Thuy Bui				06/13/2005	6.6
Notes:		
				
*******************************************************************/
SET NOCOUNT ON
DECLARE @intErrNo 		int
DECLARE @varSql			varchar(8000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix	varchar(255)
/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
--See if we should get the sent records
IF @intGetSent != 0
	SET	@intGetSent = 1
/*Delete the old records first */
TRUNCATE TABLE PersonDependentCobraCoverageCampus
/*
DELETE
FROM	PersonDependentCobraCoverageCampus
WHERE	[mapJobsID] = @intJobsID
*/
/* Insert the Persons Records from the Campus into the Clone (This Database) */
SELECT @varSql = '
	INSERT 	INTO [dbo].[PersonDependentCobraCoverageCampus] 
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[TableRecordID],
			[PersonsID],
			[DependentsID],
			[EmployersID],
			[ProductsID],
			[OptionsID],
			[eeCoverageLevelsID],
			[CoverageEnddate],
			[eeEventsID],
			[Eventdate],
			[SendStatusFlag],
			[RecordStatusFlag],
			[SendToCobraDate],
			[DataChangeDate],
			[AuditLogonID],
			[eeIRSEventID]
			)
	SELECT 	' + 
			CONVERT(varchar, @intEmployersID) + ',' + 
			CONVERT(varchar, @intJobsID) + ',' + 
			CONVERT(varchar, @intFileLoadLogID) + ',
			PDCC.[TableRecordID],
			PDCC.[PersonsID],
			PDCC.[DependentsID],
			PDCC.[EmployersID],
			PDCC.[ProductsID],
			PDCC.[OptionsID],
			PDCC.[eeCoverageLevelsID],
			PDCC.[CoverageEnddate],
			PDCC.[eeEventsID],
			PDCC.[Eventdate],
			PDCC.[SendStatusFlag],
			PDCC.[RecordStatusFlag],
			PDCC.[SendToCobraDate],
			PDCC.[DataChangeDate],
			PDCC.[AuditLogonID],
			PDCC.[eeIRSEventID]
			'
SELECT @varSql = @varSql + ' 
	FROM ' + @varLSPrefix + '[PersonDependentCobraCoverage] PDCC
			INNER JOIN ' + @varLSPrefix + '[Persons] P 				ON 	P.[EmployersID]				=	PDCC.[EmployersID]
																	AND	P.[PersonsID] 				= 	PDCC.[PersonsID]
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL 	ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0
			INNER JOIN ' + @varLSPrefix + '[Employers] E 			ON 	E.[EmployersID] 			= 	EL.[EmployersID]
	WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
	AND		PDCC.SendStatusFlag = ' + CAST(@intGetSent as varchar) + '
	AND		PDCC.RecordStatusFlag = 0'
		
--Print (@varSQL)
EXEC(@varSql)
	IF @@ERROR <> 0 
		BEGIN
			SELECT @intErrNo  = 0
			 GOTO ERRHANDLER
	END
ERRHANDLER:
   	IF @intErrNo = 0
		BEGIN		
		     RAISERROR('New records could not be inserted into PersonDependentCobraCoverageCampus table.', 16, 1)
   		END


go
dba.stagetodbo
go
