SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_KeyCombination    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_KeyCombination]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_KeyCombination]
GO
/****** Object:  Stored Procedure dbo.stp_I_KeyCombination    Script Date: 05/01/2002 3:06:56 PM ******/
Create Procedure stp_I_KeyCombination
	@CombinationTmpID int,	
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/25/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts a new record in the KeyCombination table

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @CombinationTmpID int
Declare @AuditLogonID int
Declare @CNFServerInfoID int
Declare @ReturnCode int
Declare @NewID int
Set @CombinationTmpID = 4
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Declare @StdSQL Varchar(4000)
Declare @SQLString varchar(4000)
Declare @SQLString1 nvarchar(4000)
Declare @CNFKeyCombinationID int
Declare @CNFeeTableKeysID int
Declare @CNFKeyCount int
Declare @intLoopCount int
Declare @CurrentKeyCombinationID int
Declare @ProcessFlag tinyint
Declare @NewKeyCombinationID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0
Set @intLoopCount = 1
Set @ProcessFlag = 0

BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Declare KeyCombinationTmpCursor cursor
				for Select CNFCombinationTmpID,CNFeeTableKeysID,CNFKeyCount from CNF_KeyCombinationTmp where 
					CNFCombinationTmpID  = ltrim(@CombinationTmpID)
			Open KeyCombinationTmpCursor
			Fetch Next from KeyCombinationTmpCursor into @CNFKeyCombinationID,@CNFeeTableKeysID,@CNFKeyCount
			
			while @@Fetch_Status = 0 
				BEGIN
					Set @StdSQL = 'Select   Distinct KeyCombinationID from '+ltrim(@CampDBName)+'.dbo.KeyCombination   
								where eeTableKeysID = '+ltrim(@CNFeeTableKeysID)+' and KeyCount = '+ltrim(@CNFKeyCount)
					
					If @intLoopCount = 1 and  @intLoopCount != @CNFKeyCount
						Set @SQLString = @StdSQL
					Else If @intLoopCount > 1 and @intLoopCount != @CNFKeyCount
						Set @SQLString = @StdSQL + 'and KeyCount = '+ltrim(@CNFKeyCount)+' and KeyCombinationID in ('+ltrim(@SQLString)+')'
					Else if @intLoopCount  = @CNFKeyCount
						Set @SQLString = 'Select   Distinct @CurrentKeyCombinationID = KeyCombinationID from '+ltrim(@CampDBName)+'.dbo.KeyCombination   
									where eeTableKeysID = '+ltrim(@CNFeeTableKeysID)+' and KeyCount = '+ltrim(@CNFKeyCount)+' 
									and KeyCount = '+ltrim(@CNFKeyCount)+' and KeyCombinationID in ('+ltrim(@SQLString)+')'
			--		print @SQLString
					Set @intLoopCount = @intLoopCount + 1
					Fetch Next from KeyCombinationTmpCursor into @CNFKeyCombinationID,@CNFeeTableKeysID,@CNFKeyCount
				END
			Close 	KeyCombinationTmpCursor
			Deallocate KeyCombinationTmpCursor
--			print @SQLString
			Set @SQLString1 = N''+ltrim(@SQLString)+''
			Set @paramdef = N' @CurrentKeyCombinationID int Output'
			Exec sp_executesql @SQLString1, @paramdef, @CurrentKeyCombinationID Output

--			Select @CurrentKeyCombinationID
			If @CurrentKeyCombinationID is NULL
				Set @ProcessFlag = 2
			Else
				Set @ProcessFlag = 1
			
			If @ProcessFlag = 2
				BEGIN
					Set @cmd = 'Select @NewKeyCombinationID = isnull(max(KeyCombinationID) , 0) + 1 from '+ltrim(@CampDBName)+'.dbo.Combination'
					Set @cmd1 = N''+ltrim(@cmd)+''
					Set @paramdef = N' @NewKeyCombinationID int Output'
					Exec sp_executesql @cmd1, @paramdef, @NewKeyCombinationID Output

					Set @cmd = ""		
					Set @paramdef = ""
					Set @cmd1 = ""
				END
--			Select @NewKeyCombinationID
			Set @cmd = ""		
			Set @paramdef = ""
			Set @cmd1 = ""

			If @ProcessFlag = 2 
				BEGIN
					BEGIN TRANSACTION KeyCreation
					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.Combination (KeyCombinationID,AuditLogonID)
								Values ('+ltrim(@NewKeyCombinationID)+','+ltrim(@AuditLogonID)+')'
--					print @cmd
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction

					Set @cmd = ""

					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.KeyCombination
							(KeyCombinationID,KeyCount,eeTableKeysID,AuditLogonID)
							Select '+ltrim(@NewKeyCombinationID)+',CNFKeyCount,CNFeeTableKeysID,
							'+ltrim(@AuditLogonID)+' from CNF_KeyCombinationTmp Where CNFCombinationTmpID=  '+ltrim(@CombinationTmpID)
--					print @cmd						
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
				
					Goto CommitandComplete
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID =  0
					GOTO ReturnResult
				END
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
			GOTO ReturnResult
		END
		
	RollBackTransaction:
		If @@Trancount > 0
			ROLLBACK TRANSACTION KeyCreation
		Set @ReturnCode = 1
		Set @NewID = 0
		Goto ReturnResult
	CommitandComplete:
		If @@TranCount > 0
			COMMIT TRANSACTION KeyCreation
		Set @ReturnCode = 0
		Set @NewID = @NewKeyCombinationID
	ReturnResult:	
		If @@Trancount > 0
			Set XACT_ABORT OFF
--	Select @ReturnCode
--	Select @NewID
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_KeyCombination to configuser
GO
 

