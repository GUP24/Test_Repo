
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusCOBRATables]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusCOBRATables]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusCOBRATables] 
							(
							@intEmployersId 	int,
     							@intJobsId 		int,
     							@intFileLoadLogID 	int,
     							@intGetSent		int = 0,
								@intPrintSQLOnly int = 0)
     							
	
AS


/******************************************************************
Purpose :   	This Proc will 

Inputs  :   @intEmployersId 	int,
			@intJobsId 			int,
			@intFileLoadLogID 	int,
			@intGetSent			int = 0
			    
			@intGetSent should = 0 or 1

Returns :   None

Authors	:	Christopher Richards		5/14/2002

History:	Nathan Johnson			7/16/2004	Modified
			Removed "WITH ENCRYPTION".
			
			Richard W Collins		08/23/2005	Modified
			Added Debug Print Parameter
Notes:		
				
*******************************************************************/



SET NOCOUNT ON

DECLARE @intErrNo 	int
DECLARE @varSql		nvarchar(4000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix	varchar(255)

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
					@intJobsID,
					@varLSPrefix OUTPUT


--See if we should get the sent records
IF @intGetSent != 0
	SET	@intGetSent = 1

/*Delete the old records first */
DELETE FROM PersonDependentCobraCoverageCampus 


/* Insert the Persons Records from the Campus into the Clone (This Database) */
SELECT @varSql = N'INSERT INTO [dbo].[PersonDependentCobraCoverageCampus] 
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
				[AuditLogonID]
				)
	SELECT ' + 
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
				PDCC.[AuditLogonID]
				'

	SELECT @varSql = @varSql + N' 
		FROM ' + @varLSPrefix + '[PersonDependentCobraCoverage] PDCC
				INNER JOIN ' + @varLSPrefix + '[Persons] P ON PDCC.PersonsID = P.PersonsID
				INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
		WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
		AND		EL.LocationFlag = 0
		AND		PDCC.SendStatusFlag = ' + CAST(@intGetSent as varchar) + '
		AND		PDCC.RecordStatusFlag = 0'
		

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC sp_executesql @varSql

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


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
