SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_D_EmployerFeatures    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_EmployerFeatures]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_EmployerFeatures]
GO
/****** Object:  Stored Procedure dbo.stp_D_EmployerFeatures    Script Date: 05/01/2002 3:05:48 PM ******/
CREATE Procedure stp_D_EmployerFeatures
	@EmployersID int = 0,
	@eeFeaturesID int,
	@GroupEmployerID int,
	@OverrideFlag tinyint = 0,
	@CNFServerInfoID int,
	@PreEmployersID int,	
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By		: Yogesh P
	Description		: This Procedure disables a particular feature for an Employer

	Modification Date	: 12/11/2002
	Modified By		: Yogesh P
	Description		: In case the the feature that is being deleted is the last feature for the Admin OR Employee Account Or Feature with CategoryID = 2 Then
	 The ConfigStatus for the client should be updated to not complete
	
	Modification Date	: 3/13/2002
	Modified By		: Yogesh P
	Description		:  Deletes the Default message in case the Feature is being disabled
	
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @FeatureCount int
Declare @Status int
Declare @cmd1 nvarchar(1000), @paramdef nvarchar(100),@EmpFeatureRecordID int

Declare @FeatureID int,@DBFeatureID int, @ConfigStatusID int
Declare @eeFeatureID int, @LoopCount  int, @iProcess int
Declare @i int,@Result int
Declare @TransactionName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @TransactionName = object_name(@@ProcID)
Set @i =1
Set @LoopCount = 3
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	Set @cmd1 = N''+'Select @Status = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef INNER JOIN  '+ltrim(@CampDBName)+'.dbo.eeFeatures eef ON ef.eeFeaturesID =  eef.eeFeaturesID and eef.FeatureBelongToID = '+ltrim(@eeFeaturesID)+' and
		ef.EmployersID = Case  '+ltrim(@EmployersID)+' When 0 then '+ltrim(@PreEmployersID)+' Else '+ltrim(@EmployersID)+' End '
	Set @paramdef = N' @Status int Output '
	Exec sp_executesql @cmd1,@paramdef,@Status Output

	/* Gets the ConfigStatus for the Client */
	Set @cmd1 = N''+' Select @ConfigStatusID = CNFConfigStatusID from CNF_ClientSetupInfo Where CNFClientID  = (Select convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers
	Where EmployersID = '+ltrim(@EmployersID)+')'
	Set @paramdef = N' @ConfigStatusID int Output '
	Exec sp_executesql @cmd1,@paramdef,@ConfigStatusID Output

	While @i < = @LoopCount
		BEGIN
			If @i = 1
				Set @FeatureID = 65 -- Employee Account
			Else If @i = 2
				Set @FeatureID = 66 -- Administrator Account
			Else If @i = 3
				Set @FeatureID = 2 -- represents the CategoryID for the Feature

			If @i in (1,2)
				BEGIN
					Set @cmd1 = N''+' Select @DBFeatureID = ef.eeFeaturesID from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeFeatures eef 
					ON ef.eeFeaturesID = eef.eeFeaturesID Where ef.EmployersID = '+ltrim(@EmployersID)+' and eef.FeatureBelongToID = '+ltrim(@FeatureID)+' and 	
					(Select Count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e ON ef.GroupEmployerID = e.GroupEmployerID 
					Where e.EmployersID = '+ltrim(@EmployersID)+' and ef.eeFeaturesID = '+ltrim(@FeatureID)+' ) = 1'
					Set @paramdef  = N' @DBFeatureID int Output '
					Exec sp_executesql @cmd1,@paramdef,@DBFeatureID Output
					Set @FeatureCount = @@RowCount
			
					If @FeatureCount = 1 and @eeFeatureID = @DBFeatureID
						BEGIN
							If @DBFeatureID = @eeFeatureID
									Set @iProcess = 2
						END
				END
			Else If @i = 3
				BEGIN
					If @iProcess = 1
						BEGIN
							/* Counts the no of records configured for the client for CategoryID = 2*/
							Set @cmd1 = N''+' Select @FeatureCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeFeatures eef ON
							ef.eeFeaturesID = eef.eeFeaturesID Where EmployersID = '+ltrim(@EmployersID)+' and CategoryID = '+ltrim(@FeatureID)
							Set @paramdef = N' @FeatureCount int Output'
							Exec sp_executesql @cmd1,@paramdef,@FeatureCount Output
					
							If @FeatureCount = 0
								Set @iProcess = 2
						END
				END
				
				Set @i = @i + 1
		END		
		
	If @Status = 0
		BEGIN
			If @iProcess = 2
				BEGIN TRANSACTION @TransactionName
				
			Set @cmd1 = N''+' Select @EmpFeatureRecordID = EmpFeatureRecordID  from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures Where eeFeaturesID = '+ltrim(@eeFeaturesID)+' and EmployersID = '+ltrim(@EmployersID)+' and GroupEmployerID = '+ltrim(@GroupEmployerID)+''
			Set @paramdef = N' @EmpFeatureRecordID  int Output'
			Exec sp_executesql @cmd1,@paramdef,@EmpFeatureRecordID Output

			If @CampDBName != "" and (@EmpFeatureRecordID is NOT NULL OR @EmpFeatureRecordID != 0)
				BEGIN
					Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures where EmpFeatureRecordID = '+ltrim(@EmpFeatureRecordID)
					Exec (@cmd)
					If @@Error != 0 OR @@RowCount <= 0
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction

					/** 3/13/2003 START DefaultMessage to Delete **/				
					If @EmployersID != 0
						BEGIN
							Set @cmd = ' If Exists (Select * from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage Where ProductsID = 0 and eeFeaturesID  = '+ltrim(@eeFeaturesID)+' and EmployersID= '+ltrim(@EmployersID)+')
								Delete from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage WHere EmployersID = '+ltrim(@EmployersID)+' and ProductsID = 0 and eeFeaturesID  = '+ltrim(@eeFeaturesID)
							Exec (@cmd)
							If @@Error <> 0
								GOTO RollbackTransaction
						END
					Else
						BEGIN
							Set @cmd1 = N''+' Select @Result =count(*) from '+ltrim(@CampDBName)+'.dbo.eeFeatures Where eeFeaturesID = '+ltrim(@eeFeaturesID)+' and FeatureBelongToID = 0 and CategoryID != 2 '
							Set @paramdef = N' @Result  int Output '
							Exec sp_executesql @cmd1,@paramdef,@Result Output
							
							If @Result > 0
								BEGIN
									Set @cmd = 'Declare Csr_EmployerForFeaturesList Cursor READ_ONLY For Select EmployersID from '+ltrim(@CampDBName)+'.dbo.Employers Where GroupEmployerID = '+ltrim(@GroupEmployerID)
									Exec (@cmd)
									If @@Error != 0  
										GOTO RollbackTransaction
									If (@cmd is Null) OR (@cmd = "")
										GOTO RollbackTransaction
									Open Csr_EmployerForFeaturesList
									If @@Error != 0  
										GOTO RollbackTransaction

									Fetch Next from Csr_EmployerForFeaturesList into @EmployersID

									While @@Fetch_Status = 0
										BEGIN
											Set @cmd = 'If Exists (Select * from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage Where ProductsID = 0 and eeFeaturesID  = '+ltrim(@eeFeaturesID)+' and EmployersID= '+ltrim(@EmployersID)+')
											Delete from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage WHere EmployersID = '+ltrim(@EmployersID)+' and ProductsID = 0 and eeFeaturesID  = '+ltrim(@eeFeaturesID)
											Exec (@cmd)
											If @@Error != 0 
												GOTO RollbackTransaction
											If (@cmd is Null) OR (@cmd = "")
												GOTO RollbackTransaction

											Fetch Next from Csr_EmployerForFeaturesList into @EmployersID
										END
									Close Csr_EmployerForFeaturesList
									Deallocate Csr_EmployerForFeaturesList
								END
						END
					/** 3/13/2003 END **/								
					/* Updates the ConfigStatus of the client to not complete */
					If @iProcess = 2
						BEGIN
							Set @cmd = ' Update CNF_ClientSetupInfo Set CNFConfigStatusID = Case '+ltrim(@ConfigStatusID)+' When 2 Then 1 When 3 Then 3
							When 4 Then 3 Else 1 End Where CNFClientID  = (Select convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers Where 
							EmployersID = '+ltrim(@EmployersID)+')'
							Exec (@cmd)
							If @@Error <> 0
								GOTO RollbackTransaction
						END
					GOTO CommitandComplete
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
		END
	Else If (@Status > 0  AND @OverrideFlag = 0)
		BEGIN
			Set @ReturnCode = 3
			Set @NewID = 1
			GOTO ReturnResult
		END
	Else If (@Status > 0 and @OverrideFlag = 1)
		BEGIN
			Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures Where GroupEmployerID = '+ltrim(@GroupEmployerID)
			Exec (@cmd)
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

			/** 3/13/2003 START DefaultMessage to Delete **/				
			If @EmployersID != 0
				BEGIN
					Set @cmd = ' If Exists (Select * from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage Where ProductsID = 0 and eeFeaturesID  = '+ltrim(@eeFeaturesID)+' and EmployersID= '+ltrim(@EmployersID)+')
						Delete from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage WHere EmployersID = '+ltrim(@EmployersID)+' and ProductsID = 0 and eeFeaturesID  = '+ltrim(@eeFeaturesID)
					Exec (@cmd)
					If @@Error <> 0
						GOTO RollbackTransaction
				END
			/** 3/13/2003 END **/								

			GOTO CommitandComplete
		END

RollBackTransaction:
	If @@Trancount > 0
		Rollback Transaction @TransactionName
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	If @@Trancount > 0
		Commit Transaction @TransactionName
	Set @ReturnCode = 3
	If @OverrideFlag = 1
		Set @NewID = 2
	Else
		Set @NewID = 0
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_D_EmployerFeatures to configuser
GO
 
