CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobsTrackChanges
								(

	   @mapJobsID	INT
      ,@mapTablesID INT
      ,@mapFileFormatID INT
      ,@mapRecordType VARCHAR(10)
      ,@NewFlag CHAR(5)
      ,@ChangedFlag CHAR(5)
      ,@TermedFlag CHAR(5)
      ,@TermedChangedFlag CHAR(5)
      ,@AddBackTerm BIT
      ,@AddBackTermChange BIT
      ,@ExcludeNewRecords BIT
      ,@ExcludeNewTermedRecords BIT
      ,@IncludeNDaysTermed INT
      ,@ExcludeFutureTerms BIT
      ,@ArchiveJoinClause VARCHAR(300)
      ,@UpdateTermDate BIT
      ,@TermDateFieldName VARCHAR(100)
      ,@TermDateSourceName VARCHAR(100)
      ,@TermDateSourceFieldName VARCHAR(100)
      ,@TermDateSourceJoinClause VARCHAR(300)
      ,@TermDateAddDays INT
      ,@TermDateForNulls SMALLINT
      ,@TermDateFormat INT
		)


AS


/******************************************************************
Purpose :	This Proc will 

		
Returns :   None

Authors	:	Gaye Finn		12/02/2010

History:	

Notes:		

Sample:

sp_sp_Sync_InsertUpdate_mapJobsTrackChanges 1450,1504,1516,'IB','N','C','T','TC',1,0,0,0,1,0,'A.KeyField1=B.KeyField1 AND A.KeyField2=B.KeyField2',1,'Field30',null,null,null,null,1,101



*******************************************************************/


DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

BEGIN TRY

INSERT INTO [mapJobsTrackChanges]
           ([mapJobsID]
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
           ,[TermDateFormat])

VALUES(
	  @mapJobsID	
      ,@mapTablesID 
      ,@mapFileFormatID 
      ,@mapRecordType 
      ,@NewFlag 
      ,@ChangedFlag 
      ,@TermedFlag 
      ,@TermedChangedFlag 
      ,@AddBackTerm 
      ,@AddBackTermChange 
      ,@ExcludeNewRecords 
      ,@ExcludeNewTermedRecords 
      ,@IncludeNDaysTermed 
      ,@ExcludeFutureTerms 
      ,@ArchiveJoinClause 
      ,@UpdateTermDate 
      ,@TermDateFieldName 
      ,@TermDateSourceName 
      ,@TermDateSourceFieldName 
      ,@TermDateSourceJoinClause 
      ,@TermDateAddDays 
      ,@TermDateForNulls 
      ,@TermDateFormat 
	)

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
