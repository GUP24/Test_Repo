SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployerDependentRelations    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmployerDependentRelations]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmployerDependentRelations]
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployerDependentRelations    Script Date: 05/01/2002 3:08:18 PM ******/
CREATE Procedure stp_S_EmployerDependentRelations
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/5/2002
	Created By			: Yogesh P
	Description			: This Procedure returns a List of relations the are defined and configurable.

	Modification Date	:
	Modified By			:
	Description			:
**/
/** Test Variable Definition
Declare @EmployersID int
Declare @CNFServerInfoID int
Set @EmployersID = 2
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2200)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @WhereClause varchar(100)
Declare @DomesticPartnerFlag int 

Declare @DependentShowFlag tinyint
Declare @BeneficiaryShowFlag tinyint
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select @DomesticPartnerFlag = DomesticPartnerFlag,@DependentShowFlag = DependentShowFlag,@BeneficiaryShowFlag = BeneficiaryShowFlag
	from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)
	Set @cmd1 = N''+ltrim(@cmd)+''
	Set @paramdef = N' @DomesticPartnerFlag int Output,@DependentShowFlag tinyint Output, @BeneficiaryShowFlag tinyint Output '
	Exec sp_executesql @cmd1, @paramdef, @DomesticPartnerFlag Output,@DependentShowFlag Output, @BeneficiaryShowFlag Output
	
	Set @cmd = ""
--	Select @DomesticPartnerFlag
	If @DomesticPartnerFlag = 0
		Set @WhereClause = ' Where eedr.RelationType Not In (3,5'
	Else
		Set @WhereClause = ' '
	
	If  @BeneficiaryShowFlag = 0
		BEGIN
			If len(@WhereClause) = 0
				Set @WhereClause = 'Where eedr.RelationType NOT IN (1'
			Else
				Set @WhereClause = @WhereClause + ',1'
		END
		
	If @DependentShowFlag = 0
		BEGIN
			If len(@WhereClause) = 0 
				Set @WhereClause = ' Where eedr.RelationType NOT IN (2,3,4,5'
			Else If len(@WhereClause) > 0
				Set @WhereClause = @WhereClause + ',2,3,4,5'
		END
			
	/** On 02/02/2003 **/
	/** INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = edr..AuditLogonID) as LastLogonName **/
	
	If len(@WhereClause) > 0
		Set @WhereClause = @WhereClause + ')'
	--Select @WhereClause	
	Set @cmd =	 'Select eedr.eeDependentRelationID,eedr.RelationshipName, 
				Case '+ltrim(@DependentShowFlag)+' When 0 Then 1 Else eedr.RelationType End as RelationType,
				(Select count(*)  from '+ltrim(@CampDBName)+'.dbo.EmployerDependentRelation 
				where EmployersID = '+ltrim(@EmployersID)+'  and eeDependentRelationID = eedr.eeDependentRelationID)  as IsDefined,
				edr.EmployersID,edr.RelationshipName as CustomLabel,edr.AuditLogonID,edr.EmployerKey,edr.DataChangeDate,
				Case (Select max(DataChangeDate) from '+ltrim(@CampDBName)+'.dbo.EmployerDependentRelation Where EmployersID = '+ltrim(@EmployersID)+')
					When edr.DataChangeDate then 1 Else 0 End as IsLastUpdated,
				(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u 
					INNER JOIN CNF_Logon l ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = edr.AuditLogonID) as LastLogonName
				from '+ltrim(@CampDBName)+'.dbo.eeDependentRelation eedr Left Outer Join '+ltrim(@CampDBName)+'.dbo.EmployerDependentRelation 
				edr ON eedr.eeDependentRelationID = edr.eeDependentRelationID and edr.EmployersID = '+ltrim(@EmployersID)+' '+ltrim(@WhereClause)+'
				Order By eedr.RelationshipName '
--	print @cmd
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_EmployerDependentRelations to configuser
GO

