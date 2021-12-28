create procedure stage.sp_Maintanance_RebuildTableIndexes

AS

/******************************************************************
Purpose :   Rebuilds Mapper Table Indexes

Inputs  :

Returns :   None

Authors : S Dwyer   30/10/2012

History:

02/14/2013 Added Transform% and Output% tables
Apr/28/2015 Séamus Cunningham Added Exclude Tables (QC:202461)
and added a check to only run RebuildTableIndexes on Saturday's

Notes:

Example: EXECUTE [sp_Maintanance_RebuildTableIndexes]
*******************************************************************/

BEGIN TRY

 DECLARE @intJobID Int = 1465
 DECLARE @varMessage  VARCHAR(255)
 DECLARE @varSPName  VARCHAR(255)
 DECLARE @TableList TABLE (ID INT Identity(1,1),TableName Varchar (200))
 DECLARE @iTableCount INT
 DECLARE @iRecordPosition INT
 DECLARE @varTableName VARCHAR(200)
 DECLARE @varIndexSQL VARCHAR(1000)

 Declare @dteRunDate as Date = getdate()

 ----------------------------------------------------------------------------
 SET @varSPName = 'sp_Maintanance_RebuildTableIndexes'
 ----------------------------------------------------------------------------
 If DATENAME(DW, @dteRunDate) = 'SATURDAY'
 BEGIN -- Code to run on Saturday

  INSERT INTO @TableList
  SELECT Name FROM sys.tables
  WHERE
  TYPE = 'U'

  -- Include
  AND (
   Name Like '%DataIO%'
   OR Name Like '%BSwift%'
   OR Name Like '%ETS%'
   OR Name Like '%FML%'
   OR Name Like '%BAS%')

  -- Exclude (QC:202461)
  and Name Not Like '%_Old'
  and Name Not Like '%AncientHistory'
  and Name <> 'ArchiveDataIOImportCamperaHistory'
  and Name <> 'dwMapRecord8ArchiveHistoryDuplicates'

  AND SCHEMA_NAME(schema_id) = 'dbo'

  SET @iTableCount = @@rowcount
  SET @iRecordPosition =1

  WHILE (@iRecordPosition <= @iTableCount)
  BEGIN

   SELECT  @varTableName = TableName
   FROM  @TableList
   WHERE  ID = @iRecordPosition

  SET @varIndexSQL = 'ALTER INDEX ALL ON ' + @varTableName + ' REBUILD ;'
  EXEC (@varIndexSQL)

  SET @iRecordPosition = @iRecordPosition+1

  END

  ----------------------------------------------------------------------------
  SET @varMessage = 'Total number of tables: ' + CAST(@iTableCount  AS VARCHAR)
  EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName , @varMessage, 1, -1
  ----------------------------------------------------------------------------
End -- Code to run on Saturday
Else
BEGIN

 ----------------------------------------------------------------------------
 SET @varMessage = 'Rebuild Table Indexes, will only be done on Saturdays'
 EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName , @varMessage, 1, -1
 ----------------------------------------------------------------------------
End

END TRY

BEGIN CATCH
 --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   RAISERROR(@varMessage, 16, 1)

END CATCH; 

go
dba.stagetodbo
go
