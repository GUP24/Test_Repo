SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployerFeaturesList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmployerFeaturesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmployerFeaturesList]
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployerFeaturesList    Script Date: 05/01/2002 3:08:18 PM ******/
Create Procedure stp_S_EmployerFeaturesList
	@EmployersID int,
	@ParamID int = 1,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:
	Created By		:
	Description		:

	Modification Date	: 12/31/2002
	Modified By		: Yogesh P
	Description		: In case the data being requested is for Group Level, The stored procedure will return the no of clients configured for the Group and
		and the Name of Clients associated with the group

	Modification Date	: 1/9/2003
	Modified By		: Yogesh P
	Description		: 	 Removed fields that are not is use in 5.0	 
	
	Modification Date	: 1/16/2003
	Modified By		: Yogesh P
	Description		: 	Added EmployerKey to the list of fields
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(8000)
Declare @WhereClause varchar(300)

Declare @FStmt varchar(100)
Declare @LStmt varchar(1000)
Declare @MainString varchar(2000)
Declare @EmpID int
Declare @iProcess int
Declare @Stmt varchar(4000)

Set @iProcess = 1
Set @WhereClause = ''
Set @Stmt = ''

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @ParamID = 1
		BEGIN
			Set @WhereClause = ' Where (eef.CategoryID = 3 and eef.FeatureBelongToID = 0) Order By eef.Name '
			Set @MainString = '(Select Distinct e1.Name from '+ltrim(@CampDBName)+'.dbo.Employers e1 INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef1  ON e1.EmployersID = ef1.EmployersID
					 INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeFeatures eef1 ON ef1.eeFeaturesID = eef1.eeFeaturesID Where ef1.GroupEmployerID = ef.GroupEmployerID and ef1.EmployersID  = @RefEmpID and eef1.FeatureBelongToID  = eef.eeFeaturesID)'
			
			Set @cmd = 'Declare Csr_EmployersListGroup Cursor READ_ONLY for Select  top 5 EmployersID from '+ltrim(@CampDBName)+'.dbo.Employers
				Where GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+')'
			Exec (@cmd)

			Open Csr_EmployersListGroup
			Fetch Next from Csr_EmployersListGroup into @EmpID
			While @@Fetch_Status = 0
				BEGIN
					If @iProcess = 1
						BEGIN
							Set @FStmt = '(Select Distinct e1.Name '
							Set @LStmt = ' from '+ltrim(@CampDBName)+'.dbo.Employers e1 INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef1  ON e1.EmployersID = ef1.EmployersID
							 INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeFeatures eef1 ON ef1.eeFeaturesID = eef1.eeFeaturesID Where ef1.GroupEmployerID = ef.GroupEmployerID and ef1.EmployersID  = '+ltrim(@EmpID)+' and eef1.FeatureBelongToID  = eef.eeFeaturesID)'
						END
					Else If @iProcess = 2
						BEGIN
							Set @Stmt = ltrim(@FStmt) + '+'',''+'+ ltrim(@MainString)
							Set @Stmt = replace(@Stmt,'@RefEmpID',ltrim(@EmpID))
						END
					Else 
						BEGIN
							Set @stmt = @Stmt +'+'',''+'+@MainString
							Set @Stmt = replace(@Stmt,'@RefEmpID',ltrim(@EmpID))
						END
			
					Set @iProcess = @iProcess + 1
					Fetch Next from Csr_EmployersListGroup into @EmpID
				END
			Close Csr_EmployersListGroup
			Deallocate Csr_EmployersListGroup
			/** In case there is only one client in the list and that does not have any configuration, this statement failed. Changed **/
			If @Stmt is null or len(@Stmt) = 0
				Set @Stmt  = @FStmt + @LStmt
			Else
				Set @Stmt = @Stmt + @LStmt
		END
	Else If @ParamID = 2
		BEGIN
			Set  @WhereClause = ' Where (eef.CategoryID = 2 and eef.FeatureBelongToID = 0) or eef.CategoryID in (4, 5) Order By eef1.Name,eef.Name'
			Set @Stmt = 'NULL'
		END
	Else If @ParamID = 3
		BEGIN
			Set  @WhereClause = ' Where (eef.CategoryID = 3 and eef.FeatureBelongToID != 0) Order By eef1.Name,eef.Name'
			Set @Stmt = 'NULL'
		END
	Else If @ParamID = 4
		BEGIN
			Set @WhereClause = ' Where (eef.CategoryID = 6) Order By eef.Name '
			Set @Stmt = 'Null'

		END
		
		
		/** On 02/02/2003 **/
		/** INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = ef..AuditLogonID) as LastLogonName, **/

		/** The Query was not returning the IsEnabled flag correctly and hence was causing problems on Campus**/
		Set @cmd = 'Select eef.eeFeaturesID, eef.Name as SystemFeatureName, eef.ShortFeatureName as SysShortFeatureName, eef.RequiresShortName,
			Case When ( '+ltrim(@ParamID)+' <> 3 ) then eef.CategoryID  Else eef.FeatureBelongToID End as CategoryID, eef.MandatoryFlag, eef.FeatureBelongToID, ef.EmployerKey, ef.EmployersFeaturesName, ef.EmployersShortFeatureName,
			eef1.Name as GroupFeatureName, ef.EmpFeatureRecordID, ef.EmployersID, ef.GroupEmployerID,
			Case When (eef.CategoryID = 6) then eef.DisplayOrder Else ef.FeaturesDisplayOrder End as FeaturesDisplayOrder, ef.AuditLogonID, Case isnull(ef.EmployersID, 0) When 0 then 
			Case isnull(ef.GroupEmployerID, 0) When 0 then 0 Else 1 End Else 1 End as IsConfigured, ef.DataChangeDate,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u 
			INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = ef.AuditLogonID) as LastLogonName,
			Case (Select max(DataChangeDate) from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures Where EmployersID =ef.EmployersID and GroupEmployerID = ef.GroupEmployerID)
			When ef.DataChangeDate then 1 Else 0 End as IsLastUpdated,
			(Select Count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures efs INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e ON e.GroupEmployerID = efs.GroupEmployerID and
				e.EmployersID = '+ltrim(@EmployersID)+' and efs.eeFeaturesID = eef.FeatureBelongToID and efs.EmployersID = 0) as IsEnabled,
			'+ltrim(@Stmt)+' as ClientList,
			(Select count(distinct EmployersID) from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeFeatures eef ON  ef.eeFeaturesID = eef.eeFeaturesID
			Where GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+') and EmployersID != 0) as ClientNumber,
			Case When ('+ltrim(@ParamID)+' =1 ) then "Group Feature Configuration" Else
			Case eef.CategoryID when 2 then ''Feature - For Employee Site'' when 3 then eef1.Name when 4 then ''Feature - Home Page'' when 5 then ''Feature - For My Profile '' 
				When 6 then eef.Name end End as ConfigPageSection,
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.eeDefaultMessage Where eeFeaturesID = eef.eeFeaturesID) as MessageCount
			from ('+ltrim(@CampDBName)+'.dbo.eeFeatures eef LEFT OUTER  JOIN '+ltrim(@CampDBName)+'.dbo.eeFeatures eef1 ON eef1.eeFeaturesID = eef.FeatureBelongToID)
			LEFT OUTER JOIN  '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef 
			ON eef.eeFeaturesID = ef.eeFeaturesID  and ef.GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+')  and 
			ef.EmployersID  = Case When ('+ltrim(@ParamID)+' =1 ) then 0 else '+ltrim(@EmployersID)+' end '+ltrim(@WhereClause)
--		print @cmd
		Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_S_EmployerFeaturesList to configuser
GO
 

