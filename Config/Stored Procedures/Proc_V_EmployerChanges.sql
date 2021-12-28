SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_V_EmployerChanges]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_V_EmployerChanges]
GO

Create Procedure stp_V_EmployerChanges
	@EmployersID int,
	@Name varchar(50),
	@PreName varchar(50),
	@PreBeneficiaryShowFlag tinyint,
	@BeneficiaryShowFlag tinyint,
	@PreDependentShowFlag tinyint,
	@DependentShowFlag tinyint,
	@PreDefaultUserPasswordFlag tinyint,
	@DefaultUserPasswordFlag tinyint,
	@PreGroupEmployerID int,
	@GroupEmployerID int,
	@PreGroupEmployerTypeFlag tinyint,
	@GroupEmployerTypeFlag tinyint,
	@PreGroupCount int,
	@TransactionName varchar(50) = NULL,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 11/13/2002
	Created By		: Yogesh P
	Description		: This stored procedure handles the changes related to the Employers settings. Certain changes done to the Product affects the configuration
	 of the complete employer. This procedure wil modify the relevant dependencies.

	Modification Date	:
	Modified By		:
	Description		:
**/
/** Test Variable Definition
DECLARE	@EmployersID int
DECLARE	@Name varchar(50)
DECLARE	@PreName varchar(50)
DECLARE	@PreBeneficiaryShowFlag tinyint
DECLARE	@BeneficiaryShowFlag tinyint
DECLARE	@PreDependentShowFlag tinyint
DECLARE	@DependentShowFlag tinyint
DECLARE	@PreDefaultUserPasswordFlag tinyint
DECLARE	@DefaultUserPasswordFlag tinyint
DECLARE	@PreGroupEmployerID int
DECLARE	@GroupEmployerID int
DECLARE	@PreGroupEmployerTypeFlag tinyint
DECLARE	@GroupEmployerTypeFlag tinyint
DECLARE	@PreGroupCount int
DECLARE	@TransactionName varchar(50)
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int 

Set @EmployersID = 17
Set @Name = 'Configure Client Release 4.5'
Set @PreName = 'Configure Client Release 4.5'
Set @PreBeneficiaryShowFlag = 1
Set @BeneficiaryShowFlag = 0
Set @PreDependentShowFlag = 1
Set @DependentSHowFlag = 0
Set @PreDefaultUserPasswordFlag = 1
Set @DefaultUserPasswordFlag = 0
Set @PreGroupEmployerID = 8
Set @GroupEmployerID = 20
Set @PreGroupEmployerTypeFlag = 0
Set @GroupEmployerTypeFlag = 1
Set @PreGroupCount = 1
Set @AuditLogonID = 3
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)

Declare @eeProductTypeID int
Declare @ProductNYFlag tinyint
Declare @ProductsID int
Declare @PostGroupCount int
Declare @UniqueNameCount int
Declare @TransCount int
Declare @GEReturnCode int
Declare @eeFeaturesID int 
Declare @GroupEmployerCount int
Declare @NewEmpFeatureID int
Set @ReturnCode  = -1

Set @TransCount  = @@TranCount
BEGIN
		SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

		-- This code is added to ensure that if there is only only client with GroupEmployerTypeFlag  = 0 and then same group is now being assigned to
		-- some other client then the first client's GroupEmployerTypeFlag should be updated to 1 as it is no longer only one company in that group. Also in case
		-- we are changing the Group of an employer this condition needs to be checked 	-- 8/28/2002-- Yogesh 	-- Change Request By : Raymond
		Set @cmd1 = N''+' Select @PostGroupCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.Employers Where GroupEmployerID = '+ltrim(@GroupEmployerID)+''
		Set @paramdef = N''+' @PostGroupCount int Output '
		Exec sp_executesql @cmd1,@paramdef,@PostGroupCount Output

		If @PreGroupEmployerID != @GroupEmployerID and (@PreGroupCount = 2 OR @PostGroupCount  =2)
				Exec stp_M_GroupEmployerStatus @EmployersID,@GroupEmployerID,@PreGroupEmployerID,@CNFServerInfoID

			/* This Code updates theGroupEmployerName in case there is a change in the Employer name when the GroupEmployerTypeFlag is 0 i.e. it is
				Self as group.It checks whether there is any group with the changed name. In case it does find a group with the same name it changes the Employer 
				Name but not the Group Name -- 08/28/2002 -- Yogesh --Change Request By : Raymond */
			If @GroupEmployerTypeFlag = 0 and @PreGroupEmployerTypeFlag =0 and @PreName != @Name
				BEGIN
					Set @cmd1 = N''+' Select @UniqueNameCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.GroupEmployer Where GroupEmployerName = "'+ltrim(@Name)+'" and
						GroupEmployerID != '+ltrim(@GroupEmployerID)+''
					Set @paramdef = N''+' @UniqueNameCount int Output '
					Exec sp_executesql @cmd1,@paramdef,@UniqueNameCount Output

					If @UniqueNameCount  = 0
						BEGIN
							Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.GroupEmployer Set GroupEmployerName = "'+ltrim(@Name)+'",AuditLogonID = '+ltrim(@AuditLogonID)+'
								Where GroupEmployerID = '+ltrim(@GroupEmployerID)
							Exec (@cmd)
							If @@Error != 0 OR @@RowCount <= 0 
								GOTO RollBackTransaction
							If (@cmd is Null) OR (@cmd = "")
								GOTO RollbackTransaction
						END
				END
--		Select 'Tested'
		/** Code to Handle the Features and Group Features in Case of Changes to the GroupEmployerID**/
		/** When previously the Employer was configured for a specific group and is updated to "Self as Group" **/
		if Cursor_Status('global','Csr_GroupFeatures_ToNewGroup') <> -3
			DEALLOCATE Csr_GroupFeatures_ToNewGroup
		
		If @PreGroupEmployerTypeFlag = 1 and @GroupEmployerTypeFlag = 0
			BEGIN
				Set @cmd = ' Declare Csr_GroupFeatures_ToNewGroup Cursor For Select eeFeaturesID from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures 
					Where EmployersID = 0 and GroupEmployerID = '+ltrim(@PreGroupEmployerID)
--					print @cmd
				Exec (@cmd)

				Open Csr_GroupFeatures_ToNewGroup
				If @@Error != 0
					GOTO RollBackTransaction

				Fetch Next from Csr_GroupFeatures_ToNewGroup into @eeFeaturesID
				While @@Fetch_Status = 0
					BEGIN
						Set @cmd1 = N''+' Select @NewEmpFeatureID = isnull(max(EmpFeatureRecordID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures '
						Set @paramdef = N' @NewEmpFeatureID int Output '
						Exec sp_executesql @cmd1,@paramdef,@NewEmpFeatureID Output
						/** FeaturesDisplayOrder,FeaturesDescription,EmployerKey,AuditLogonID) Select  '+ltrim(@NewEmpFeatureID)+','+ltrim(@eeFeaturesID)+', **/
						/** 0,'+ltrim(@GroupEmployerID)+',EmployersFeaturesName,FeaturesDisplayOrder,FeaturesDescription,EmployerKey,'+ltrim(@AuditLogonID)+' **/
						Set @cmd = ' Insert into '+ltrim(@CampDBName)+'.dbo.EmployersFeatures
						(EmpFeatureRecordID,eeFeaturesID,EmployersID,GroupEmployerID,EmployersFeaturesName,
						FeaturesDisplayOrder,EmployerKey,AuditLogonID) Select  '+ltrim(@NewEmpFeatureID)+','+ltrim(@eeFeaturesID)+',
						0,'+ltrim(@GroupEmployerID)+',EmployersFeaturesName,FeaturesDisplayOrder,EmployerKey,'+ltrim(@AuditLogonID)+'
						from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures Where EmployersID = 0 and eeFeaturesID = '+ltrim(@eeFeaturesID)+' 	and GroupEmployerID = '+ltrim(@PreGroupEmployerID)
						
						--print @cmd
						Exec (@cmd)
						If @@Error != 0 OR @@RowCount <= 0
							GOTO RollbackTransaction

						Fetch Next from Csr_GroupFeatures_ToNewGroup into @eeFeaturesID
					END
				Close Csr_GroupFeatures_ToNewGroup
				Deallocate Csr_GroupFeatures_ToNewGroup
				
				Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.EmployersFeatures 
					Set GroupEmployerID = '+ltrim(@GroupEmployerID)+',AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where EmployersID = '+ltrim(@EmployersID)+' and GroupEmployerID = '+ltrim(@PreGroupEmployerID)
				Exec (@cmd)
				If @@Error != 0
					GOTO RollBackTransaction
					
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin Where EmployersID = '+ltrim(@EmployersID)
				Exec (@cmd)
				If @@Error != 0
					GOTO RollBackTransaction
				
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.ReportsDescAdministrator Where EmployersID = '+ltrim(@EmployersID)+' and GroupEmployerID = '+ltrim(@PreGroupEmployerID)
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
			END
		
		/** When Employer changes from one group to another OR previously was configured for "Self as Group" and now for specific group **/
		If ((@GroupEmployerID != @PreGroupEmployerID) and (@PreGroupEmployerTypeFlag = @GroupEmployerTypeFlag) and @GroupEmployerTypeFlag = 1) OR
			(@PreGroupEmployerTypeFlag = 0 and @GroupEmployerTypeFlag = 1)			
			BEGIN
				Set @cmd = 	'Delete from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures Where EmployersID = '+ltrim(@EmployersID)+' and GroupEmployerID = '+ltrim(@PreGroupEmployerID)+' and
				eeFeaturesID in (Select eeFeaturesID from '+ltrim(@CampDBName)+'.dbo.eeFeatures Where FeatureBelongToID in	(Select eeFeaturesID from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures Where 
				GroupEmployerID = '+ltrim(@PreGroupEmployerID)+' and EmployersID = 0 and eeFeaturesID NOT IN (Select eeFeaturesID from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures 
				Where GroupEmployerID = '+ltrim(@GroupEmployerID)+' and EmployersID = 0)))'
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
				
				If @PreGroupEmployerTypeFlag = 0
					BEGIN
						Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures Where EmployersID= 0 and GroupEmployerID = '+ltrim(@PreGroupEmployerID)
						Exec (@cmd)
						If @@Error != 0
							GOTO RollbackTransaction
					END
					
				Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.EmployersFeatures Set GroupEmployerID = '+ltrim(@GroupEmployerID)+' Where 
				EmployersID = '+ltrim(@EmployersID)+' and GroupEmployerID = '+ltrim(@PreGroupEmployerID)
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
				
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin Where EmployersID = '+ltrim(@EmployersID)
				Exec (@cmd)
				If @@Error != 0
					GOTO RollBackTransaction
				
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.ReportsDescAdministrator Where EmployersID = '+ltrim(@EmployersID)+' and GroupEmployerID = '+ltrim(@PreGroupEmployerID)
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
			END

		/** If This client is the only client within that group then all information including the Group has to be deleted **/
		/** All Administrators are deleted for the Group **/
		If @GroupEmployerID >  0 and @PreGroupEmployerTypeFlag = 0 and @PreGroupEmployerID != @GroupEmployerID  -- If Previous was Self and Now it is Other 0 to 8
			BEGIN
				Set @cmd1 = N''+' Select @GroupEmployerCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID != '+ltrim(@EmployersID)+' and GroupEmployerID = '+ltrim(@PreGroupEmployerID)
				Set @paramdef = N' @GroupEmployerCount int Output '
				Exec sp_executesql @cmd1,@paramdef,@GroupEmployerCount Output
				If @GroupEmployerCount  = 0
					BEGIN
						Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.Administration Where GroupEmployerID = '+ltrim(@PreGroupEmployerID)
						Exec (@cmd)
						If @@Error != 0
							GOTO RollbackTransaction
							
						Exec stp_D_GroupEmployer @PreGroupEmployerID,@CNFServerInfoID ,@GEReturnCode Output
					END
			END 

		
		/* Any changes done to the BeneficiaryShowFlag and\or DependentShowFlag is reflected in the Products\NextYearProducts table for
				BeneficiaryFlag and\or DependentFlag resp */
		/* In case the BeneficiaryFlag is being changed from 1 to 0 then the Custom Message for that Product also needs to change. The existing message
		 will be deleted and a new message for Beneficiary Flag = 0 will be created*/
			if Cursor_Status('global','Csr_ProductBenMessage') <> -3
				DEALLOCATE Csr_ProductBenMessage
		 
		If  @BeneficiaryShowFlag = 0 and @PreBeneficiaryShowFlag = 1
			BEGIN
				Set @cmd = 'Declare Csr_ProductBenMessage INSENSITIVE Cursor for Select ProductsID,eeProductTypeID,NYFlag = 0  from '+ltrim(@CampDBName)+'.dbo.Products Where EmployersID = '+ltrim(@EmployersID)+' and BeneficiaryFlag = 1 and eeProductTypeID NOT IN (1,2,8,9,10) 
				UNION  Select ProductsID,eeProductTypeID,NYFlag = 1  from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where EmployersID = '+ltrim(@EmployersID)+' and BeneficiaryFlag = 1 and eeProductTypeID NOT IN (1,2,8,9,10) Order By NYFlag '
				Exec (@cmd)
				Open Csr_ProductBenMessage
				Fetch Next from Csr_ProductBenMessage into @ProductsID,@eeProductTypeID,@ProductNYFlag

				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.Products Set BeneficiaryFlag = 0,AuditLogonID = '+ltrim(@AuditLogonID)+'  Where EmployersID = '+ltrim(@EmployersID)
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
--				Select 'CY Product Flags Updated '
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.NextYearProducts Set BeneficiaryFlag = 0,AuditLogonID = '+ltrim(@AuditLogonID)+'  Where EmployersID = '+ltrim(@EmployersID)
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
--				Select 'NY Product Flags Updated '
				While @@Fetch_Status = 0
				BEGIN
					Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage Where ProductsID = '+ltrim(@ProductsID)+' and
						eeASPPageID IN (Select CNFASPPageID from CNF_CustomMessageLookup_SYS Where CNFProductTypeID = '+ltrim(@eeProductTypeID)+' and
						CNFAEFlag = Case '+ltrim(@ProductNYFlag)+' When 0 then 1 when 1 then 2 End and 
						CNFBeneficiaryFlag = Case '+ltrim(@eeProductTypeID)+' When 1 then 0 when 2 then 0 when 3 then 1 when 4 then 1 when 5 then 1 when 6 then 1When 7 then 0 End )'
--					sELECT 'Message Delete'
					Exec(@cmd)
					If @@Error != 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction

					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage
						(EmployersID,eeASPPageID,eeASPSectionID,eeASPSectionName,eeFeaturesID,
						BenDepFlag,CurrentAEFlag,PersonsAdminFlag,ProductsID,Message,AuditLogonID)
						Select '+ltrim(@EmployersID)+',eeASPPageID,eeASPSectionID,eeASPSectionName,eeFeaturesID,
						BenDepFlag,CurrentAEFlag,PersonsAdminFlag,'+ltrim(@ProductsID)+',Message,'+ltrim(@AuditLogonID)+' from 
						'+ltrim(@CampDBName)+'.dbo.eeDefaultMessage Where ProductTypeID = '+ltrim(@eeProductTypeID)+' and
						eeASPPageID IN (Select CNFASPPageID from CNF_CustomMessageLookup_SYS Where CNFProductTypeID = '+ltrim(@eeProductTypeID)+' and
						CNFAEFlag = Case '+ltrim(@ProductNYFlag)+' When 0 then 1 when 1 then 2 End and 
					CNFBeneficiaryFlag = Case '+ltrim(@eeProductTypeID)+' When 1 then 0 when 2 then 0 when 3 then 0 	when 4 then 0 when 5 then 0 when 6 then 0 When 7 then 0 End )'
					Exec (@cmd)
					If @@Error != 0  
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
--					Select 'Message Create '
					Fetch Next from Csr_ProductBenMessage into @ProductsID,@eeProductTypeID,@ProductNYFlag	
				END
			END

		/* Changes to the DependentFlag will result in changes to the Student Age and NonStudent Age in the Options table as these fields are dependent  on
		 the DependentFlag setting*/
		If  @DependentShowFlag = 0 and @PreDependentShowFlag = 1
			BEGIN
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.Products Set DependentFlag = 0,AuditLogonID = '+ltrim(@AuditLogonID)+'  Where EmployersID = '+ltrim(@EmployersID)
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
--				Select 'CY Dep'
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.NextYearProducts Set DependentFlag = 0,AuditLogonID = '+ltrim(@AuditLogonID)+'  Where EmployersID = '+ltrim(@EmployersID)
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
--				Select 'NY Dep'
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.Options Set StudentAge = 0,NonStudentAge = 0,AuditLogonID = '+ltrim(@AuditLogonID)+'  Where EmployersID = '+ltrim(@EmployersID)+' and
				ProductsID in (Select ProductsID from '+ltrim(@CampDBName)+'.dbo.Products Where EmployersID = '+ltrim(@EmployersID)+')'
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
--				Select 'CY Options Dep '
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.NextYearOptions Set StudentAge = 0,NonStudentAge = 0,AuditLogonID = '+ltrim(@AuditLogonID)+'  Where EmployersID = '+ltrim(@EmployersID)+' and
				ProductsID in (Select ProductsID from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where EmployersID = '+ltrim(@EmployersID)+')'
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
--				Select 'NY Options Dep '
				
			END

		/** All Beneficiary Relations to be deleted as the Employer does not want to use Beneficiaries. 12/9/2002 **/			
		If @BeneficiaryShowFlag = 0 and @PreBeneficiaryShowFlag = 1
			BEGIN
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployerDependentRelation  Where EmployersID = '+ltrim(@EmployersID)+' and eeDependentRelationID in
				(Select eeDependentRelationID from '+ltrim(@CampDBName)+'.dbo.eeDependentRelation Where RelationType = 1)'
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
			END

		/** All Dependent Relations to be deleted as the Employer does not want to use Dependents 12/9/2002 **/		
		If @DependentShowFlag = 0 and @PreDependentShowFlag = 1
			BEGIN
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployerDependentRelation  Where EmployersID = '+ltrim(@EmployersID)+' and eeDependentRelationID in
				(Select eeDependentRelationID from '+ltrim(@CampDBName)+'.dbo.eeDependentRelation Where RelationType != 1)'
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
			END
			
		/* Changes to the Default User Password Flag causes the information in the EmployerUserPassword flag to be deleted**/
		If @DefaultUserPasswordFlag  = 0 and @PreDefaultUserPasswordFlag = 1
			BEGIN
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployerUserPassword	 Where EmployersID = '+ltrim(@EmployersID)
				Exec (@cmd)
				If @@Error != 0 
					GOTO RollBackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction
--				sELECT 'uSER Delete'
			END
	
			Goto CommitandComplete

RollBackTransaction:
	if Cursor_Status('global','Csr_ProductBenMessage') <> -3
		DEALLOCATE Csr_ProductBenMessage
	if Cursor_Status('global','Csr_GroupFeatures_ToNewGroup') <> -3
		DEALLOCATE Csr_GroupFeatures_ToNewGroup
	If @TransCount > 0 
		ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	GOTO ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
ReturnResult:
--Print @ReturnCode
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_V_EmployerChanges to configuser
GO
