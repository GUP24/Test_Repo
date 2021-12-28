SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_Copy_OptionsLevels]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_Copy_OptionsLevels]
GO
Create Procedure dbo.stp_Copy_OptionsLevels
	@SourceSvrID    int, 
	@DestSvrID      int,
	@SourceID       int, 
	@DestID 			int,
	@AuditLogonID int,
	@SourceProductsID int,
	@SourceOptionsID int,
	@DestProductsID int,
	@DestOptionsID int,
	@PartofParentCopy tinyint = 0,
	@CopyNextYear        tinyint = 0,
	@JobNumber      int    output,
	@Message        nvarchar(255) output, 
	@RetVal         tinyint       output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 2/27/2003
	Created By		: Yogesh
	Description		: This Procedure copies the OptionsLevels for a new employer

	Modification Date	: 3/17/2004
	Modified By		: Subhash
	Description		: New columns added in 5.5 release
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

declare @Stage      tinyint
declare @LastStage  tinyint

Declare @OptionsLevelsTable varchar(50)
Declare @OptionsLevelsTextTable varchar(50)
Declare @NewFlag tinyint
Declare @NewOptionsLevelsID int
Declare @SourceOptionsLevelsID int


Set @StartTrans = @@TranCount
SET @MyName = Object_Name(@@ProcID)
Set @Str1 = 'Null'
Set @NewFlag  = 0
BEGIN
	If @StartTrans = 0 -- Begins a Transaction onlyif the copy is not a part of the parent employer copy.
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


	Exec stp_S_CampusDatabaseName @SourceSvrID, @SourceCampDBName Output
	Exec stp_S_CampusDatabaseName @DestSvrID, @DestCampDBName Output
	
	Set @cmd1 = N''+' Select @Result = count(*) from '+ltrim(@SourceCampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@SourceID)
	Set @paramdef = N' @Result int Output '
	Exec sp_executesql @cmd1,@paramdef,@Result Output
	

  /* Check for an error */
	select @Error = @@ERROR
	if ( @Error<>0 )
	begin
		select @Status=10
		goto error_handler
	end

	IF @Result IS NULL 
	BEGIN
		/* Either the source or destination employer does not exist */
		SELECT @Status = 1
		SELECT @Messagenum = 2
		GOTO error_handler
	END

		-- CODE for Source Employer not present
		
	Set @cmd1 = N''+' Select @Result = count(*) from '+ltrim(@DestCampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@SourceID)
	Set @paramdef = N' @Result int Output '
	Exec sp_executesql @cmd1,@paramdef,@Result Output

  /* Check for an error */
	select @Error = @@ERROR
	if ( @Error<>0 )
	begin
		select @Status=10
		goto error_handler
	end

	IF @Result IS NULL 
	BEGIN
		/* Either the source or destination employer does not exist */
		SELECT @Status = 1
		SELECT @Messagenum = 2
		GOTO error_handler
	END
	
	/******** MAIN CODE**********************/
	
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
	
	
	While @Stage <= @LastStage
		BEGIN --select * from OptionsLevelsText where 0=1
			If @Stage = 1
				Set @OptionsLevelsTextTable = 'NextYearOptionsLevelsText'
			Else
				Set @OptionsLevelsTextTable = 'OptionsLevelsText'
			
			Set @cmd = ' INSERT into '+ltrim(@DestCampDBName)+'.dbo.'+ltrim(@OptionsLevelsTextTable)+'
			(EmployersID,ProductsID,OptionsID,LevelFlag,LevelText,LevelTypeFlag,EmployerKey,AuditLogonID,EOIProcessFlag, EOIAmountFlag, EOIPermittedAmount, NewHireEOIPermittedAmount)
			Select '+ltrim(@DestID)+','+ltrim(@DestProductsID)+','+ltrim(@DestOptionsID)+',LevelFlag,
			LevelText,LevelTypeFlag,EmployerKey,'+ltrim(@AuditLogonID)+', EOIProcessFlag, EOIAmountFlag, EOIPermittedAmount, NewHireEOIPermittedAmount from '+ltrim(@SourceCampDBName)+'.dbo.'+ltrim(@OptionsLevelsTextTable)+'
			Where ProductsID = '+ltrim(@SourceProductsID)+' and OptionsID ='+ltrim(@SourceOptionsID)+' and EmployersID = '+ltrim(@SourceID)
			Exec (@cmd)
			Set @Error = @@Error
			If @Error != 0
				BEGIN
					Set @Status= 10
					GOTO error_handler
				END
			
			Set @Stage = @Stage + 1
		END
	
		
	Set @Stage = 0
	Set @LastStage = 0
	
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

	While @Stage <= @LastStage
		BEGIN
			If @Stage = 1
				Set @OptionsLevelsTable = 'NextYearOptionsLevels'
			Else
				Set @OptionsLevelsTable = 'OptionsLevels'

			Set @cmd = ' Declare Csr_OptionsLevelsCopy Cursor For Select OptionsLevelsID from '+ltrim(@SourceCampDBName)+'.dbo.'+ltrim(@OptionsLevelsTable)+'
			Where ProductsID = '+ltrim(@SourceProductsID)+' and OptionsID = '+ltrim(@SourceOptionsID)+' and EmployersID = '+ltrim(@SourceID)
			Exec (@cmd)
			Set @Error = @@Error
			If @Error != 0
				BEGIN
					Set @Status = 10
					goto error_handler
				END

			Open Csr_OptionsLevelsCopy
			Fetch Next from Csr_OptionsLevelsCopy into @SourceOptionsLevelsID

			While @@Fetch_Status = 0
				BEGIN
					If exists (Select *  from CNF_CopyAdditionalInfo Where JobID = ltrim(@JobNumber) and CNFTableKeysID = 12 and SourceID = ltrim(@SourceOptionsLevelsID))
						Select  @NewOptionsLevelsID = DestinationID from CNF_CopyAdditionalInfo Where JobID = ltrim(@JobNumber) and CNFTableKeysID = 12 and SourceID = ltrim(@SourceOptionsLevelsID)
					Else
						BEGIN
							Set @cmd1=N''+' SET @result= (select max(MaxID) + 1 as MaxID from (select isnull(max(OptionsLevelsID),0) as MaxID from ['+ltrim(@DestCampDBName)+'].[dbo].[OptionsLevels] with (READUNCOMMITTED) union select isnull(max(OptionsLevelsID),0) as MaxID from ['+ltrim(@DestCampDBName)+'].[dbo].[NextYearOptionsLevels] with (READUNCOMMITTED) ) As MaxIDs)' + ''
							Set @paramdef=N' @result int OUTPUT ' 
							EXEC sp_executesql @cmd1, @paramdef, @NewOptionsLevelsID OUTPUT

							/* Check for an error */
							 select @Error = @@ERROR
							if ( @Error<>0 )
							begin
								select @Status=10
								goto error_handler
							end

							if @JobNumber is not null and @SourceOptionsLevelsID is not null
								insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 12, @SourceOptionsLevelsID, @NewOptionsLevelsID)

							/* Check for an error */
							 select @Error = @@ERROR
							if ( @Error<>0 )
							begin
								select @Status=10
								goto error_handler
							end

					END
					--select * from OptionsLevels where 0=1
					Set @cmd = 'Insert into '+ltrim(@DestCampDBName)+'.dbo.'+ltrim(@OptionsLevelsTable)+' (OptionsLevelsID,EmployersID,ProductsID,OptionsID,LevelFlag,
					LevelName,LevelDisplayOrder,LevelProcessOrder,MinimumVolume,MaximumVolume,MaxVolSalMultiple,IncrementalAmount,VolumeFlag,EmployerKey,AuditLogonID, NewHireMinimumVolume, NewHireMaximumVolume)
					Select '+ltrim(@NewOptionsLevelsID)+','+ltrim(@DestID)+','+ltrim(@DestProductsID)+','+ltrim(@DestOptionsID)+',LevelFlag,
					LevelName,LevelDisplayOrder,LevelProcessOrder,MinimumVolume,MaximumVolume,MaxVolSalMultiple,IncrementalAmount,VolumeFlag,EmployerKey,'+ltrim(@AuditLogonID)+', NewHireMinimumVolume, NewHireMaximumVolume 
					 from '+ltrim(@SourceCampDBName)+'.dbo.'+ltrim(@OptionsLevelsTable)+' Where OptionsLevelsID = '+ltrim(@SourceOptionsLevelsID)
					 Exec (@cmd)

					/* Check for an error */
					 select @Error = @@ERROR
					if ( @Error<>0 )
					begin
						select @Status=10
						goto error_handler
					end
				

					Fetch Next from Csr_OptionsLevelsCopy into @SourceOptionsLevelsID
				END
				Close Csr_OptionsLevelsCopy
				Deallocate Csr_OptionsLevelsCopy
				
				Set @NewOptionsLevelsID = NULL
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

    if CURSOR_STATUS('global', 'Csr_OptionsLevelsCopy') <> -3 -- Change for CursorName
       deallocate Csr_OptionsLevelsCopy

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
