CREATE PROCEDURE stage.sp_Sync_Select_mapJobsTrackChanges
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gaye Finn		12/02/2010

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_Sync_Select_mapJobsTrackChanges 7001, 1450


*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


BEGIN TRY

SELECT [mapJobsID]
      ,[mapTablesID]
      ,[mapFileFormatID]
      ,[mapRecordType]
      ,[NewFlag]
      ,[ChangedFlag]
      ,[TermedFlag]
      ,[TermedChangedFlag]
      ,[AddBackTerm]
      ,[AddBackTermChange]
      ,[ExcludeNewRecords]
      ,[ExcludeNewTermedRecords]
      ,[IncludeNDaysTermed]
      ,[ExcludeFutureTerms]
      ,[ArchiveJoinClause]
      ,[UpdateTermDate]
      ,[TermDateFieldName]
      ,[TermDateSourceName]
      ,[TermDateSourceFieldName]
      ,[TermDateSourceJoinClause]
      ,[TermDateAddDays]
      ,[TermDateForNulls]
      ,[TermDateFormat]
  FROM 
		[mapJobsTrackChanges]
WHERE	
		mapJobsID = @intJobsID

END TRY

BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	SELECT @varMessage = @varSPName + ':' + ERROR_MESSAGE()
	
	RAISERROR(@varMessage, 16, 1)

	END CATCH;

go
dba.stagetodbo
go
