SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_Copy_BillingCycle]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_Copy_BillingCycle]
GO
Create Procedure stp_Copy_BillingCycle
	@SourceSvrID		int, 
	@DestSvrID		int,
	@SourceID		int, 
	@DestID 		int,
	@SourceProductsID	int,
	@SourceOptionsID	int,
	@DestProductsID	int,
	@DestOptionsID		int,
	@AuditLogonID		int,
	@PartofParentCopy	tinyint = 0,
	@JobNumber		int output,
	@Message		nvarchar(255) output, 
	@RetVal			tinyint output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 3/4/2003
	Created By		: yogesh
	Description		: this procdure copies over the Billing Rule and Cycle defined for the Source Product and Option

	Modification Date	: 4/28/2003
	Modified By		: yogesh
	Description		: this procedure is modified to handle the BillingRuleID and BillingCycleID scenarios for the changes in table.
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


Declare @SourceBillingCycleID int ,@NewBillingCycleID int, @SourceBillingRuleID int, @NewBillingRuleID int

Set @StartTrans = @@TranCount
SET @MyName = Object_Name(@@ProcID)
Set @Str1 = 'Null'

BEGIN
	If @StartTrans = 0 -- Begins a Transaction only if the copy is not a part of the parent employer copy.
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
	
	Set @TableName = 'EmployersBillingCycle'
	
	Set @cmd1 = N''+' Select @SourceBillingCycleID = BillingCycleID from '+ltrim(@SourceCampDBName)+'.dbo.EmployersBillingCycle Where
	EmployersID = '+ltrim(@SourceID)+' and ProductsID = '+ltrim(@SourceProductsID)+' and OptionsID = '+ltrim(@SourceOptionsID)
	Set @paramdef = N' @SourceBillingCycleID int Output '
	Exec sp_executesql @cmd1,@paramdef,@SourceBillingCycleID Output
	Set @Error = @@Error
	If @Error != 0
		BEGIN
			Set @Status= 10
			GOTO error_handler
		END

	
	Select @NewBillingCycleID  = DestinationID from CNF_CopyAdditionalInfo Where JobID  = ltrim(@JobNumber) and CNFTableKeysID = 31 and SourceID = ltrim(@SourceBillingCycleID)
	
	If (@NewBillingCycleID is NULL OR @NewBillingCycleID = 0) and (@SourceBillingCycleID is NOT NULL and @SourceBillingCycleID > 0)
		BEGIN
			Set @cmd1 =  N''+' Select @NewBillingCycleID = isnull(max(BillingCycleID),0) + 1 from '+ltrim(@DestCampDBName)+'.dbo.EmployersBillingCycle '
			Set @paramdef = N' @NewBillingCycleID int Output '
			Exec sp_executesql @cmd1,@paramdef,@NewBillingCycleID Output
			Set @Error = @@Error
			If @Error != 0
				BEGIN
					Set @Status= 10
					GOTO error_handler
				END

			
			If @JobNumber is NOT NULL
				BEGIN
					Insert into CNF_CopyAdditionalInfo(JobID,CNFTableKeysID,SourceID,DestinationID) Values(@JobNumber,31,@SourceBillingCycleID,@NewBillingCycleID)
					Set @Error = @@Error
					If @Error != 0
						BEGIN
							Set @Status= 10
							GOTO error_handler
						END
				END
		END
	
	If (@NewBillingCycleID > 0)
		BEGIN
			Set @cmd = ' Insert into '+ltrim(@DestCampDBName)+'.dbo.'+ltrim(@TableName)+' (EmployersID,ProductsID,OptionsID,
			CycleFrequency,NbOfWeek_Month,DateDays,EmployerKey,AuditLogonID,BillingCycleID,BillingCycleName) Select '+ltrim(@DestID)+','+ltrim(@DestProductsID)+',
			'+ltrim(@DestOptionsID)+',CycleFrequency,NbOfWeek_Month,DateDays,EmployerKey,'+ltrim(@AuditLogonID)+','+ltrim(@NewBillingCycleID)+',BillingCycleName from 
			'+ltrim(@SourceCampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@SourceProductsID)+' and OptionsID = '+ltrim(@SourceOptionsID)+'
			and EmployersID = '+ltrim(@SourceID)
	
			Exec (@cmd)

			Set @Error = @@Error
			If @Error != 0
				BEGIN
					Set @Status= 10
					GOTO error_handler
				END
		END

	Set @TableName = 'EmployersBillingRule'	
	
	Set @cmd1 = N''+' Select @SourceBillingRuleID  = BillingRuleID from '+ltrim(@SourceCampDBName)+'.dbo.EmployersBillingRule Where EmployersID = '+ltrim(@SourceID)+' and 
	ProductsID = '+ltrim(@SourceProductsID)+' and OptionsID = '+ltrim(@SourceOptionsID)
	Set @paramdef = N' @SourceBillingRuleID int Output '
	Exec sp_executesql @cmd1,@paramdef,@SourceBillingRuleID Output
	Set @Error = @@Error
	If @Error != 0
		BEGIN
			Set @Status= 10
			GOTO error_handler
		END
	
	Select @NewBillingRuleID  = DestinationID from CNF_CopyAdditionalInfo Where JobID = ltrim(@JobNumber) and CNFTableKeysID = 32 and SourceID = ltrim(@SourceBillingRuleID)
	
	If (@NewBillingRuleID is NULL or @NewBillingRuleID   = 0) and (@SourceBillingRuleID is NOT NULL and @SourceBillingRuleID > 0)
		BEGIN
			Set @cmd1 = N''+' Select @NewBillingRuleID  = isnull(max(BillingRuleID),0) + 1 from '+ltrim(@DestCampDBName)+'.dbo.EmployersBillingRule '
			Set @paramdef = N' @NewBillingRuleID int Output '
			Exec sp_executesql @cmd1,@paramdef,@NewBillingRuleID Output
			Set @Error = @@Error
			If @Error != 0
				BEGIN
					Set @Status= 10
					GOTO error_handler
				END
			
			If @JobNumber is NOT NULL
				BEGIN
					Insert into CNF_CopyAdditionalInfo(JobID,CNFTableKeysID,SourceID,DestinationID) Values(@JobNumber,32,@SourceBillingRuleID,@NewBillingRuleID)
					Set @Error = @@Error
					If @Error != 0
						BEGIN
							Set @Status= 10
							GOTO error_handler
						END
				END
		END
			
	If @NewBillingRuleID > 0
		BEGIN
			Set @cmd = 'Insert into '+ltrim(@DestCampDBName)+'.dbo.'+ltrim(@TableName)+' (EmployersID,ProductsID,OptionsID,
			TerminatedBillingRuleID,EffectiveBillingRuleID,EmployerKey,AuditLogonID,BillingRuleID,BillingRuleName) Select '+ltrim(@DestID)+','+ltrim(@DestProductsID)+',
			'+ltrim(@DestOptionsID)+',TerminatedBillingRuleID,EffectiveBillingRuleID,EmployerKey,'+ltrim(@AuditLogonID)+','+ltrim(@NewBillingRuleID)+',BillingRuleName from 
			'+ltrim(@SourceCampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@SourceProductsID)+' and OptionsID = '+ltrim(@SourceOptionsID)+'
			and EmployersID = '+ltrim(@SourceID)

			Exec (@cmd)

			Set @Error = @@Error
			If @Error != 0
				BEGIN
					Set @Status= 10
					GOTO error_handler
				END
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
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
