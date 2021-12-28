Create Procedure stage.sp_JobLogic_Dominion_DataParse
      (    
		@intClientID		as int,     
		@intJobID			as int,  
		@TableName			as VarChar(255),
		@RecordType			as Char(2),
		@mapFileFormatsId	as int,
		@intRecordTypePos	as int
      )    
As Begin

/******************************************************************  
Purpose :	This Proc will move data for Dominion from the Dominion Data in table
			to the various record in files  
  
Inputs  :   ClientID  
			JobID  
			TableName
			RecordType
			mapFileFormatsId
  
Returns :   None  
  
Authors :	Sean Macklin	28-April-2011
  
History:   
  
Notes:    
  
*******************************************************************/  
  
Declare	@intError    int,
		@varMessage    varchar(255),  
		@varStoredProc   varchar(200),  
		@varLogMsg    varchar(500),  
		@vcRegValue    varchar(255),    
		@intJobRunLogID   int

/*  
Declare
	@intClientID  int,
	@intJobID   int,  
	@TableName VarChar(255),
	@RecordType Char(2),
	@mapFileFormatsId int
  
Select
	@intClientID  = 2003`1
	@intJobID    = 1573
	@TableName = 'wcDomLibClaimSummary',
	@RecordType = '01',
	@mapFileFormatsId = 1636
*/  
SET @varStoredProc = 'sp_JobLogic_Dominion_DataParse'   

Declare @ColumnName VarChar(255),
		@ColumnValue VarChar(max),
		@InsertStatement VarChar (max),
		@SelectStatement VarChar (max)

/******************************************************************  
  Get CurrentJobRunLogID  
*******************************************************************/  
  
SET  @varLogMsg = 'Get CurrentJobRunLogID'    
    
EXEC sp_mapGetDBRegValue @intClientID,     
       @intJobID,     
       'CurrentJobRunLogID',    
       @vcRegValue OUTPUT    
           
SET  @intJobRunLogID = @vcRegValue    
    
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
  
/******************************************************************  
  Move Data
*******************************************************************/  
   
Set @varLogMsg = 'Move Data'  
  
Set @InsertStatement = 'Insert Into ' + @TableName + ' (mapDataChangeDate,mapJobID,mapJobRunLogID,mapDirectionFlag,mapSystemID,mapClientID,mapRecordType,mapActionCode,mapErrorCode'
Set @SelectStatement = 'Select GetDate(),DI.mapJobID,DI.mapJobRunLogID,DI.mapDirectionFlag,DI.mapSystemID,DI.mapClientID,'''
						+ @RecordType + ''',Null,Null'

Declare FileFormats_cursor Cursor For
	Select
		',' +FieldName,
		',SubString (IsNull(DI.Field1,Replicate ('' '',2000)),' + Cast (PositionStart As VarChar) + ',' + Cast (Length As VarChar) + ')'
	From mapFieldFormats
	Where mapFileFormatsId = @mapFileFormatsId
	Order By PositionStart

Open FileFormats_cursor;

Fetch Next From FileFormats_cursor 
Into @ColumnName, @ColumnValue;

While @@FETCH_STATUS = 0
Begin
	Select	@InsertStatement = @InsertStatement + @ColumnName,
			@SelectStatement = @SelectStatement + @ColumnValue
	
	Fetch Next From FileFormats_cursor 
	Into @ColumnName, @ColumnValue;
End
Close FileFormats_cursor;
Deallocate FileFormats_cursor;

Set @InsertStatement = @InsertStatement + ') '
Set @SelectStatement = @SelectStatement + 'From wcDominionDataIn DI Where mapJobId = ' + Cast (@intJobId As VarChar) + ' And SubString (Field1,'+ Cast (@intRecordTypePos As VarChar) + ',2) = ''' + @RecordType + ''''

Exec (@InsertStatement + @SelectStatement)
  
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
IF @@ERROR != 0     
Begin
  SET @intError = 1    
  GOTO ERRORHANDLER    
End
  
Return
  
ERRORHANDLER:  
	--Get the SP Name
	Select @varStoredProc = OBJECT_NAME(@@PROCID)

	
  
	-- Store the Error Message in the var  
	SELECT @varMessage =   
		CASE @intError  
		WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'  
		ELSE 'General Error at ' + Cast(@intError as varchar)  
	END  
  
	--This will Raise the Error with the SP Name :: Error Message Set Above  
	SET @varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')  
   
	/*************************************************************************  
	Log Error and Conclude Job Logging to mapDataProcessorMonitor  
	*************************************************************************/  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0  
   
   
	RAISERROR(@varMessage, 16, 1)  
	Return
End