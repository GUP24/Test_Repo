SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_EmployerFeatures    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_EmployerFeatures]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_EmployerFeatures]
GO
/****** Object:  Stored Procedure dbo.stp_I_EmployerFeatures    Script Date: 05/01/2002 3:06:56 PM ******/
CREATE Procedure stp_I_EmployerFeatures
	@EmpFeatureRecordID int = NULL,
	@EmployersID int = 0,
	@eeFeaturesID int,
	@GroupEmployerID int ,
	@EmployersFeaturesName varchar(100) = NULL,
	@EmployersFeaturesShortName varchar(100) = NULL,
	@FeaturesDisplayOrder int,
	@AuditLogonID int,
	@EmployerKey varchar(30) = Null,
	@CNFServerInfoID int,
	@ReturnCode int Output,
	@NewID int Output
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By		: Yogesh P
	Description		: This procedure inserts a new record in the EmployersFeatures table.

	Modification Date	: 1/9/2003
	Modified By		: Yogesh P
	Description		: Removed FeaturesDescription field as it is no longer in the DB

	Modification Date	: 3/13/2003
	Modified By		: Yogesh P
	Description		:	 The Default Message is populated when the Feature is enabled
**/

/** Test Variable Definition
Declare	@EmployersID int
Declare	@eeFeaturesID int
Declare	 @EmployersFeaturesName varchar(100)
Declare	@FeaturesDisplayOrder int
Declare	@FeaturesDescription varchar(1000)
Declare	@IsSelected int
Declare	@AuditLogonID int
Declare	@ReturnCode int 
Declare 	@CNFServerInfoID int
Declare @EmployerKey varchar(30)
Set @EmployersID = 2
Set @eeFeaturesID = 9
Set @IsSelected = 1
Set @AuditLogonID = 3333
Set @EmployersFeaturesName = "Testing"
Set @FeaturesDescription = "T"
Set @FeaturesDisplayOrder = 1
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(6000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)
Declare @FeatureCount int
Declare @TransactionName varchar(50),@Result int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @TransactionName = object_name(@@ProcID)
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @EmployersID is NULL
		Set @EmployersID = 0
		
	--Set @cmd1 = N''+' Select @EmployersFeaturesName = Name  from '+ltrim(@CampDBName)+'.dbo.eeFeatures Where eeFeaturesID = '+ltrim(@eeFeaturesID)+''
	--Set @paramdef = N' @EmployersFeaturesName varchar(100) Output '
	--Exec sp_executesql @cmd1,@paramdef,@EmployersFeaturesName Output
	
	Set @cmd1 = ""
	Set @paramdef = ""

	Set @cmd1 = N''+' Select @FeatureCount = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures Where eeFeaturesID = '+ltrim(@eeFeaturesID)+' and EmployersID = '+ltrim(@EmployersID)+' and GroupEmployerID = '+ltrim(@GroupEmployerID)+''
	Set @paramdef = N' @FeatureCount int Output'
	Exec sp_executesql @cmd1,@paramdef,@FeatureCount Output
	
	Set @cmd1 = ""
	Set @paramdef = ""
	
	If @FeatureCount  = 0
		BEGIN
			BEGIN TRANSACTION @TransactionName
			Set @cmd1 = N''+' Select @EmpFeatureRecordID = isnull(max(EmpFeatureRecordID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures'+''
			Set @paramdef = N' @EmpFeatureRecordID int Output '
			Exec sp_executesql @cmd1,@paramdef,@EmpFeatureRecordID Output

			If @CampDBName ! = ""
				BEGIN
					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.EmployersFeatures
					(EmpFeatureRecordID, eeFeaturesID, EmployersID, GroupEmployerID, EmployersFeaturesName, EmployersShortFeatureName,
					FeaturesDisplayOrder, EmployerKey, AuditLogonID) Values('+ltrim(@EmpFeatureRecordID)+',
					'+ltrim(@eeFeaturesID)+','+isnull(ltrim(str(@EmployersID)),0)+','+ltrim(@GroupEmployerID)+',"'+ltrim(@EmployersFeaturesName)+'", ' + ltrim(@EmployersFeaturesShortName) + ',
					'+ltrim(@FeaturesDisplayOrder)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
				--	print @cmd
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction

					/** 3/13/2003 START **/
						Set @cmd1 = N''+' Select @Result =count(*) from '+ltrim(@CampDBName)+'.dbo.eeFeatures Where eeFeaturesID = '+ltrim(@eeFeaturesID)+' and FeatureBelongToID = 0 and CategoryID != 2  '
						Set @paramdef = N' @Result  int Output '
						Exec sp_executesql @cmd1,@paramdef,@Result Output
						
						If (@EmployersID is NULL or @EmployersID  = 0) and @Result > 0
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
										Set @cmd = 'If (Select  count(*)  from '+ltrim(@CampDBName)+'.dbo.eeDefaultMessage Where ProductTypeID = 0 and eeFeaturesID  = '+ltrim(@eeFeaturesID)+') > 0 AND 
										(Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage Where EmployersID = '+ltrim(@EmployersID)+' and eeFeaturesID = '+ltrim(@eeFeaturesID)+' and
										ProductsID = 0) = 0
										Insert into '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage(EmployersID,eeASPPageID,eeASPSectionID,eeASPSectionName,eeFeaturesID,
										BenDepFlag,CurrentAEFlag,PersonsAdminFlag,ProductsID,Message,AuditLogonID)	Select '+ltrim(@EmployersID)+',eeASPPageID,eeASPSectionID,
										eeASPSectionName,eeFeaturesID,BenDepFlag,CurrentAEFlag,PersonsAdminFlag,0,Message,'+ltrim(@AuditLogonID)+' from 
										'+ltrim(@CampDBName)+'.dbo.eeDefaultMessage  eedm Where ProductTypeID = 0 and eeFeaturesID = '+ltrim(@eeFeaturesID)+' and
										(Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage Where EmployersID = '+ltrim(@EmployersID)+' and 
										eeASPPageID = eedm.eeASPPageID and eeAspSectionID = eedm.eeAspSectionID and eeFeaturesID = '+ltrim(@eeFeaturesID)+' and ProductTypeID = 0) = 0'
										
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
/*
						Else
							BEGIN
								Set @cmd = 'If (Select  count(*)  from '+ltrim(@CampDBName)+'.dbo.eeDefaultMessage Where ProductTypeID = 0 and eeFeaturesID  = '+ltrim(@eeFeaturesID)+') > 0 AND 
								(Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage Where EmployersID = '+ltrim(@EmployersID)+' and eeFeaturesID = '+ltrim(@eeFeaturesID)+' and
								ProductsID = 0) = 0
								Insert into '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage(EmployersID,eeASPPageID,eeASPSectionID,eeASPSectionName,eeFeaturesID,
								BenDepFlag,CurrentAEFlag,PersonsAdminFlag,ProductsID,Message,AuditLogonID)	Select '+ltrim(@EmployersID)+',eeASPPageID,eeASPSectionID,
								eeASPSectionName,eeFeaturesID,BenDepFlag,CurrentAEFlag,PersonsAdminFlag,0,Message,'+ltrim(@AuditLogonID)+' from 
								'+ltrim(@CampDBName)+'.dbo.eeDefaultMessage  eedm Where ProductTypeID = 0 and eeFeaturesID = '+ltrim(@eeFeaturesID)+'  and
								(Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage Where EmployersID = '+ltrim(@EmployersID)+' and 
								eeASPPageID = eedm.eeASPPageID and eeAspSectionID = eedm.eeAspSectionID and eeFeaturesID = '+ltrim(@eeFeaturesID)+' and ProductTypeID = 0) = 0 '
								Exec (@cmd)
								If @@Error != 0  
									GOTO RollbackTransaction
								If (@cmd is Null) OR (@cmd = "")
									GOTO RollbackTransaction
							END							
							/** 3/13/2003 END **/
*/
					Goto CommitandComplete
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = 0
					GOTO ReturnResult
				END
		END
	Else
		BEGIN
			Set @ReturnCode = 2
			Set @NewID = 0
			GOTO ReturnResult
		END
		
RollBackTransaction:
	If Cursor_Status('global','Csr_EmployerForFeaturesList') <> -3
		deallocate Csr_EmployerForFeaturesList
	If @@TranCount > 0
		ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	if @@TranCount > 0
		COMMIT TRANSACTION @TransactionName
	Set @ReturnCode = 0
	Set @NewID = @EmpFeatureRecordID
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_EmployerFeatures to configuser
GO
 

