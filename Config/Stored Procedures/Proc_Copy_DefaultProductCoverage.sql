SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_Copy_DefaultCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_Copy_DefaultCoverage]
GO
Create Procedure stp_Copy_DefaultCoverage
	@SourceSvrID    int, 
	@DestSvrID      int,
	@SourceID       int, 
	@DestID 			int,
	@SourceProductsID int,
	@SourceOptionsID int,
	@DestProductsID int,
	@DestOptionsID int,
	@AuditLogonID int,
	@PartofParentCopy tinyint = 0,
	@CopyNextYear   tinyint = 0,
	@JobNumber      int    output,
	@Message        nvarchar(255) output, 
	@RetVal         tinyint       output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/4/2003
	Created By		: yogesh
	Description		: this procedure copies the default coverages 

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @SourceCampDBName varchar(50)
Declare @DestCampDBName varchar(50)

Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @Str1 varchar(10)


Declare @MyName varchar(50)
Declare @StartTrans int
Declare @MessageNum int
Declare @Result int
Declare @Error int
Declare @Status int

Declare @TableName varchar(50)
Declare @Stage      tinyint
Declare @LastStage  tinyint


Set @StartTrans = @@TranCount
SET @MyName = Object_Name(@@ProcID)
Set @Str1 = 'Null'

BEGIN
	If @StartTrans = 0 -- Begins a Transaction onlyif the copy paycycle is not a part of the parent employer copy.
		BEGIN TRANSACTION @MyName


	-- basic information checking and gathering	
	If (@SourceSvrID is NULL OR @SourceSvrID = 0) OR (@DestSvrID is NULL OR @DestSvrID  = 0)
		 BEGIN
		        SELECT @Status = 1
		        SET @MessageNum = 4
		        GOTO error_handler
		  END		

	If (@SourceID is NULL OR @SourceID = 0) OR (@DESTID IS NULL OR @DestID = 0)
		BEGIN
	        SELECT @Status = 1
	        SET @MessageNum = 2
	        GOTO error_handler
		END

	If (@SourceProductsID is NULL OR @SourceProductsID = 0) OR (@DestProductsID IS NULL OR @DestProductsID = 0)
		BEGIN
	        SELECT @Status = 1
	        SET @MessageNum = 9
	        GOTO error_handler
		END
	
	If (@SourceOptionsID is NULL OR @SourceOptionsID = 0) OR (@DestOptionsID IS NULL OR @DestOptionsID = 0)
		BEGIN
					SELECT @Status = 1
					SET @MessageNum = 4
					GOTO error_handler
		END

	Exec stp_S_CampusDatabaseName @SourceSvrID, @SourceCampDBName Output
	Exec stp_S_CampusDatabaseName @DestSvrID, @DestCampDBName Output
	
	Set @cmd1 = N''+' Select @Result = count(*) from '+ltrim(@SourceCampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@SourceID)
	Set @paramdef = N' @Result int Output '
	Exec sp_executesql @cmd1,@paramdef,@Result Output
	
	
	If @Result is NULL OR @Result = 0
		BEGIN
	        SELECT @Status = 1
	        SET @MessageNum = 2
	        GOTO error_handler
		END

		
	Set @cmd1 = N''+' Select @Result = count(*) from '+ltrim(@DestCampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@SourceID)
	Set @paramdef = N' @Result int Output '
	Exec sp_executesql @cmd1,@paramdef,@Result Output

	If @Result is NULL OR @Result = 0
		BEGIN
	        SELECT @Status = 1
	        SET @MessageNum = 3
	        GOTO error_handler
		END

	If @CopyNextYear = 0
		BEGIN
			Set @Stage = 0
			If @PartofParentCopy = 1
				Set @LastStage = 1
			Else
				Set @LastStage = 0
		END
	Else
		BEGIN
			Set @Stage = 1
			Set @LastStage = 1
		END
	
	/******** MAIN CODE**********************/	
	While @Stage <= @LastStage
		BEGIN
			If @Stage = 1
				Set @TableName = 'NextYearDefaultProductCoverage'
			Else
				Set @TableName = 'DefaultProductCoverage'
			
			
			Set @cmd = 'Insert into '+ltrim(@DestCampDBName)+'.dbo.'+ltrim(@TableName)+' (EmployersID,ProductsID,ProcessOrder,
			DefaultOptionsID,DefaultCoverageLevelsID,DefaultCoverageAmount,EmployerKey,AuditLogonID) Select '+ltrim(@DestID)+','+ltrim(@DestProductsID)+',
			ProcessOrder,'+ltrim(@DestOptionsID)+',DefaultCoverageLevelsID,DefaultCoverageAmount,EmployerKey,'+ltrim(@AuditLogonID)+' from
			'+ltrim(@SourceCampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@SourceProductsID)+' and DefaultOptionsID = '+ltrim(@SourceOptionsID)+' 
			and EmployersID = '+ltrim(@SourceID)
			
			Exec (@cmd)
			Set @Error = @@Error
			If @Error != 0
				BEGIN
					Set @Status= 10
					GOTO error_handler
				END

			Set @Stage = @Stage + 1			
		END	

		If @StartTrans =  0 
			COMMIT TRANSACTION @MyName
			
		exec cfg_Copy_LogHeader 0,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName, 0, 0, @AuditLogonID, @JobNumber output

		if @Message is not null
			set @Message = @Message + ' ' + char(13)
		else 
			set @Message = ''

		set @Message= '' + @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFDisplay=1 AND CNFMessageNumber=0)

		set @RetVal=0

		if @StartTrans = 0
			select Log.CNFCopyJobLogID, CNFJobRunDate, CNFJobFailed, Log.AuditLogonID, CNFSPName, CNFSourceServer, CNFDestServer, CNFSourceEmployer, CNFDestEmployer, ltrim(isnull(CNFParam1Name,'')) as CNFParamlist, List.CNFMessageNumber, List.CNFMessageType, CNFSysErrORMessage, CNFCopyLogMSgsID, CNFMessage from CNF_CopyLog as Log INNER JOIN (CNF_CopyLogMessages INNER JOIN CNF_CopyMessages_SYS as List On CNF_CopyLogMessages.CNFMessageNumber=List.CNFMessageNumber) ON Log.CNFCopyJobLogID=CNF_CopyLogMessages.CNFCopyJobLogID where Log.CNFCopyJobLogID=@Jobnumber ORDER BY CNFSequence
	return

error_handler:

	if @StartTrans = 0
			ROLLBACK TRANSACTION @MyName

 if @Status <> 0 
       begin     
            /* A status of 10 means SQL server reported an error.  Fetch the error description from the sysmessages table. */
            if @Status=10
               begin

                  /* SQL Server internal (system) errOR : */
                  exec dbo.cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , 1000, @Error, @AuditLogonID, @JobNumber Output
                  if @Message is not null
                     set @Message = @Message + ' ' + char(13)
                  else 
                     set @Message = ''

                  select @Message = @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFDisplay=1 AND CNFMessageNumber=1000)

               end
            else 
               begin    
               /* business rule or logic violation : */ 

                  exec cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @DestID, @MyName , @MessageNum, 0, @AuditLogonID, @JobNumber output
                  if @Message is not null
                     set @Message = @Message + ' ' + char(13)
                  else 
                     set @Message = ''

                  select @Message = @Message + (select CNFMessage from CNF_CopyMessages_SYS where CNFMessageNumber = @MessageNum and CNFDisplay=1)
               end
        end 
 
 	set @RetVal=1

    if @StartTrans = 0
        select Log.CNFCopyJobLogID, CNFJobRunDate, CNFJobFailed, Log.AuditLogonID, CNFSPName, CNFSourceServer, CNFDestServer, CNFSourceEmployer, CNFDestEmployer, ltrim(isnull(CNFParam1Name,'')) as CNFParamlist, List.CNFMessageNumber, List.CNFMessageType, CNFSysErrORMessage, CNFCopyLogMSgsID, CNFMessage from CNF_CopyLog as Log INNER JOIN (CNF_CopyLogMessages INNER JOIN CNF_CopyMessages_SYS as List On CNF_CopyLogMessages.CNFMessageNumber=List.CNFMessageNumber) ON Log.CNFCopyJobLogID=CNF_CopyLogMessages.CNFCopyJobLogID where Log.CNFCopyJobLogID=@Jobnumber ORDER BY CNFSequence

	return
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_Copy_DefaultCoverage to configuser
GO