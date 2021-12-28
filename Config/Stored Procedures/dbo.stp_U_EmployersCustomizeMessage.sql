SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/****** Object:  Stored Procedure dbo.stp_U_EmployersCustomizeMessage    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_EmployersCustomizeMessage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_EmployersCustomizeMessage]
GO
/****** Object:  Stored Procedure dbo.stp_U_EmployersCustomizeMessage    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stp_U_EmployersCustomizeMessage
	@EmployersID int,
	@eeASPPageID int,
	@eeASPSectionID int,
	@eeFeaturesID int,
	@Message varchar(3000),
	@CNFServerInfoID int,
	@EmployerKey varchar(30) = Null,	
	@AuditLogonID int,
	@ProductsID int = 0,
	@ReturnCode int Output
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/12/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the EmployersCustomizeMessage table in Campus

	Modification Date	: 3/14/2003
	Modified By		: yogesh
	Description		: The script has been modified to handle the insert of a CustomMessage Also.
	
	Modification Date	: 12/10/2004
	Modified By		: yogesh
	Description		: The procedure was entering messages for CategoryID = 4,5,6 for all employers within that group. These are not group level messages.
						, fixed the procedure to filter out these categories.
	
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(7000)
Declare @Str1 varchar(50)
Declare @MessageCount int
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TransactionName varchar(50),@Result int
Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @TransactionName = object_name(@@ProcID)
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			BEGIN TRANSACTION @TransactionName
			/** 3/14/2003 START **/
			If @ProductsID = 0
				BEGIN
					Set @cmd1 = N'' + ' Select @MessageCount = count(*) from ' + ltrim(@CampDBName) + '.dbo.EmployersCustomizeMessage Where
					EmployersID = ' + ltrim(@EmployersID) + ' and eeASPPageID = ' + ltrim(@eeASPPageID) + ' and eeASPSectionID = ' + ltrim(@eeASPSectionID) + '
					and eeFeaturesID = ' + ltrim(@eeFeaturesID) + ' and ProductsID = ' + ltrim(@ProductsID)
					Set @paramdef = N' @MessageCount int Output '
					Exec sp_executesql @cmd1, @paramdef, @MessageCount Output

					/** 6.0 change **/
					If @MessageCount > 0 and (@Message is null or @Message = '')
						Begin
							Set @cmd1 = 'delete from ' + ltrim(@CampDBName) + '.dbo.EmployersCustomizeMessage where EmployersID = ' + ltrim(@EmployersID) + ' and eeASPPageID = ' + ltrim(@eeASPPageID) + ' and eeAspSectionID = ' + ltrim(@eeASPSectionID) + ' and eeFeaturesID = ' + ltrim(@eeFeaturesID)
							Exec sp_executesql @cmd1
							GOTO CommitandComplete
						End

					If @MessageCount = 0 and @Message is not null and @Message <> ''
						BEGIN
								Set @cmd1 = N'' + ' Select @Result = count(*) from ' + ltrim(@CampDBName) + '.dbo.eeFeatures Where eeFeaturesID = ' + ltrim(@eeFeaturesID) + ' and FeatureBelongToID = 0  and CategoryID not in (2,4,5,6)'
								Set @paramdef = N' @Result int Output '
								Exec sp_executesql @cmd1, @paramdef, @Result Output
								
								If @Result > 0
									BEGIN
										Set @cmd = 'Declare Csr_EmployerForMessageList Cursor READ_ONLY For Select EmployersID from ' + ltrim(@CampDBName) + '.dbo.Employers Where GroupEmployerID = (
										Select GroupEmployerID from ' + ltrim(@CampDBName) + '.dbo.Employers WHere EmployersID= ' + ltrim(@EmployersID) + ')'
										Exec (@cmd)
										If @@Error != 0  
											GOTO RollbackTransaction
										If (@cmd is Null) OR (@cmd = "")
											GOTO RollbackTransaction
										Open Csr_EmployerForMessageList
										If @@Error != 0  
											GOTO RollbackTransaction
								
										Fetch Next from Csr_EmployerForMessageList into @EmployersID
								
										While @@Fetch_Status = 0
											BEGIN
												Set @cmd = ' Insert into '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage (EmployersID,eeASPPageID,eeASPSectionID,eeASPSectionName,eeFeaturesID,
												BenDepFlag,CurrentAEFlag,PersonsAdminFlag,ProductsID,Message,AuditLogonID)	Select '+ltrim(@EmployersID)+',eeASPPageID,eeASPSectionID,
												eeASPSectionName,eeFeaturesID,BenDepFlag,CurrentAEFlag,PersonsAdminFlag,'+ltrim(@ProductsID)+',"'+ltrim(@Message)+'",'+ltrim(@AuditLogonID)+' from 
												'+ltrim(@CampDBName)+'.dbo.eeDefaultMessage  eedm Where eeASPPageID = '+ltrim(@eeASPPageID)+' and eeASPSectionID = '+ltrim(@eeASPSectionID)+'
												and eeFeaturesID = '+ltrim(@eeFeaturesID)+' and ProductTypeID = 0  and 
												(Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage Where EmployersID = '+ltrim(@EmployersID)+' and 
												eeASPPageID = eedm.eeASPPageID and eeAspSectionID = eedm.eeAspSectionID and eeFeaturesID = '+ltrim(@eeFeaturesID)+' and ProductTypeID = 0) = 0 '
												Exec (@cmd)
												If @@Error != 0 
													GOTO RollbackTransaction
												If (@cmd is Null) OR (@cmd = "")
													GOTO RollbackTransaction
												Fetch Next from Csr_EmployerForMessageList into @EmployersID

											END
										Close Csr_EmployerForMessageList
										Deallocate Csr_EmployerForMessageList
										GOTO CommitandComplete
									END
								Else
									BEGIN
												Set @cmd = ' Insert into '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage (EmployersID,eeASPPageID,eeASPSectionID,eeASPSectionName,eeFeaturesID,
												BenDepFlag,CurrentAEFlag,PersonsAdminFlag,ProductsID,Message,AuditLogonID)	Select '+ltrim(@EmployersID)+',eeASPPageID,eeASPSectionID,
												eeASPSectionName,eeFeaturesID,BenDepFlag,CurrentAEFlag,PersonsAdminFlag,'+ltrim(@ProductsID)+',"'+ltrim(@Message)+'",'+ltrim(@AuditLogonID)+' from 
												'+ltrim(@CampDBName)+'.dbo.eeDefaultMessage  eedm Where eeASPPageID = '+ltrim(@eeASPPageID)+' and eeASPSectionID = '+ltrim(@eeASPSectionID)+'
												and eeFeaturesID = '+ltrim(@eeFeaturesID)+' and ProductTypeID = 0  and 
												(Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage Where EmployersID = '+ltrim(@EmployersID)+' and 
												eeASPPageID = eedm.eeASPPageID and eeAspSectionID = eedm.eeAspSectionID and eeFeaturesID = '+ltrim(@eeFeaturesID)+' and ProductTypeID = 0) = 0 '
												Exec (@cmd)
												If @@Error != 0 
													GOTO RollbackTransaction
												If (@cmd is Null) OR (@cmd = "")
													GOTO RollbackTransaction
												
												GOTO CommitandComplete
									END
						END
				END
				
			
			/** 3/14/2003 END **/
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage
				Set	Message = "'+ltrim(@Message)+'",EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
				AuditLogonID = '+ltrim(@AuditLogonID)+' Where	EmployersID = '+ltrim(@EmployersID)+' and 
				eeASPPageID = '+ltrim(@eeASPPageID)+' and	eeFeaturesID = '+ltrim(@eeFeaturesID)+' and 
				eeASPSectionID = '+ltrim(@eeASPSectionID)+' and ProductsID = '+ltrim(@ProductsID)
			
			Exec (@cmd)
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

			Set @cmd1 = N''+' Select @Result = count(*) from '+ltrim(@CampDBName)+'.dbo.eeFeatures Where eeFeaturesID = '+ltrim(@eeFeaturesID)+' and FeatureBelongToID = 0 and CategoryID not in (2,4,5,6)'
			Set @paramdef = N' @Result int Output '
			Exec sp_executesql @cmd1,@paramdef,@Result Output

			If @Result  > 0
				BEGIN
					Set @cmd = 'Declare Csr_EmployerForMessageList Cursor READ_ONLY For Select EmployersID from '+ltrim(@CampDBName)+'.dbo.Employers Where GroupEmployerID = (
					Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers WHere EmployersID= '+ltrim(@EmployersID)+') and EmployersID != '+ltrim(@EmployersID)
					Exec (@cmd)
					If @@Error != 0  
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
					Open Csr_EmployerForMessageList
					If @@Error != 0  
						GOTO RollbackTransaction

					Fetch Next from Csr_EmployerForMessageList into @EmployersID

					While @@Fetch_Status = 0
						BEGIN
							Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage
							Set	Message = "'+ltrim(@Message)+'",EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
							AuditLogonID = '+ltrim(@AuditLogonID)+' Where	EmployersID = '+ltrim(@EmployersID)+' and 
							eeASPPageID = '+ltrim(@eeASPPageID)+' and	eeFeaturesID = '+ltrim(@eeFeaturesID)+' and 
							eeASPSectionID = '+ltrim(@eeASPSectionID)+' and ProductsID = '+ltrim(@ProductsID)

							Exec (@cmd)
							If @@Error != 0 
								GOTO RollbackTransaction
							If (@cmd is Null) OR (@cmd = "")
								GOTO RollbackTransaction
							Fetch Next from Csr_EmployerForMessageList into @EmployersID						
						END
					Close Csr_EmployerForMessageList
					Deallocate Csr_EmployerForMessageList

				END
			GOTO CommitandComplete				
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

	RollBackTransaction:
		If @@TranCount > 0
			ROLLBACK TRANSACTION @TransactionName
		Set @ReturnCode = 1
		Goto ReturnResult
	CommitandComplete:
		If @@TranCount > 0
			COMMIT TRANSACTION @TransactionName
		Set @ReturnCode = 0
	ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
 

