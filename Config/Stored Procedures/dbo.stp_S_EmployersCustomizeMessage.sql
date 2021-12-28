SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployersCustomizeMessage    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmployersCustomizeMessage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmployersCustomizeMessage]
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployersCustomizeMessage    Script Date: 05/01/2002 3:08:18 PM ******/
CREATE Procedure stp_S_EmployersCustomizeMessage
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int,
	@ParamID int
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/11/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Customized messages for a particular Employer

	Modification Date	: 4/17/2002
	Modified By		: Yogesh P
	Description		: This procedue is being modified to include the ProductsID and the ProductName in  the object

	Modification Date	: 12/6/2002
	Modified By		: Yogesh P
	Description		: This procedue will now return four different resultsets based on the ParamID
		ParamID = 0  and NYFlag = 0 -- Only Generic Messages(CY)
		ParamID = 0 and NYFlag  = 1 Only Generic Messages(NY)
		ParamID = 1 and NYFlag = 0 Products (CY)
		ParamID = 1 and NYFlag = 1 Products (NY)
**/


/** Test Variable Definition
Declare @CNFServerInfoID int
Declare @EmployersID int
Declare @NYFlag tinyint
Declare @ParamID int

Set @NYFlag = 1
Set @CNFServerInfoID = 1
Set  @EmployersID = 1
Set @ParamID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(6000)
Declare @TableName varchar(50)
Declare @WhereClause varchar(720)

Set @WhereClause = ' '
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

		If @ParamID = 1
		BEGIN
			If @NYFlag = 0
				BEGIN
					Set @TableName = 'Products'
					Set @WhereClause =  ' ecm.ProductsID IN (Select ProductsID  from '+ltrim(@CampDBName)+'.dbo.Products
					Where EmployersID = '+ltrim(@EmployersID)+') Where eedm.CurrentAEFlag in (0,2)  and eedm.ProductTypeID > 0 Order By ProductName'
				END
			Else If @NYFlag = 1
				BEGIN
					Set @TableName = 'NextYearProducts'
					Set @WhereClause =  ' ecm.ProductsID IN (Select ProductsID  from '+ltrim(@CampDBName)+'.dbo.NextYearProducts
					Where EmployersID = '+ltrim(@EmployersID)+') Where eedm.CurrentAEFlag  = 1 and eedm.ProductTypeID > 0 Order By ProductName'
				END
			Else
				BEGIN
					Set @TableName = 'Products'
					Set @WhereClause =  ' ecm.ProductsID IN (Select ProductsID  from '+ltrim(@CampDBName)+'.dbo.Products
					Where EmployersID = '+ltrim(@EmployersID)+') Where eedm.CurrentAEFlag  in (0,2) and eedm.ProductTypeID > 0 Order By ProductName'
				END
		END
		Else If @ParamID = 0
		BEGIN
			If @NYFlag = 0
				BEGIN
					Set @TableName = 'Products'
					Set @WhereClause = ' Where ((ecm.ProductsID = 0 and ecm.EmployersID =  '+ltrim(@EmployersID)+') or (ecm.EmployersID is Null)) and eedm.ProductTypeID = 0 and eedm.CurrentAEFlag in (0,2) /* and
					(eedm.eeFeaturesID = 0 OR eedm.eeFeaturesID in (Select ef.eeFeaturesID from
					'+ltrim(@CampDBName)+'.dbo.eeFeatures eef INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef
					ON ef.eeFeaturesID = eef.eeFeaturesID and ef.EmployersID = Case eef.FeatureBelongToID When 0 Then
					Case eef.CategoryID When 2 Then '+ltrim(@EmployersID)+' Else 0 End
					 Else
					'+ltrim(@EmployersID)+' end and ef.GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers
					Where EmployersID = '+ltrim(@EmployersID)+')))*/'
				END
			Else If @NYFlag = 1
				BEGIN
					Set @TableName = 'NextYearProducts'
					Set @WhereClause = ' Where ((ecm.ProductsID = 0 and ecm.EmployersID =  '+ltrim(@EmployersID)+') or (ecm.EmployersID is Null)) and eedm.ProductTypeID = 0 and eedm.CurrentAEFlag = 1 /*and
					(eedm.eeFeaturesID = 0 OR eedm.eeFeaturesID in (Select ef.eeFeaturesID from
					'+ltrim(@CampDBName)+'.dbo.eeFeatures eef INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef
					ON ef.eeFeaturesID = eef.eeFeaturesID and ef.EmployersID = Case eef.FeatureBelongToID When 0 Then Case eef.CategoryID When 2 Then '+ltrim(@EmployersID)+' Else 0 End  Else
					'+ltrim(@EmployersID)+' end  and ef.GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers
					Where EmployersID = '+ltrim(@EmployersID)+')))*/'
				END
			Else
				BEGIN
					Set @TableName = 'Products'
					Set @WhereClause = 'Where ((ecm.ProductsID = 0 and ecm.EmployersID =  '+ltrim(@EmployersID)+') or (ecm.EmployersID is Null)) and eedm.CurrentAEFlag in (0,2) /*and
					(eedm.eeFeaturesID = 0 OR eedm.eeFeaturesID in (Select ef.eeFeaturesID from
					'+ltrim(@CampDBName)+'.dbo.eeFeatures eef INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef
					ON ef.eeFeaturesID = eef.eeFeaturesID and ef.EmployersID = Case eef.FeatureBelongToID When 0 Then Case eef.CategoryID When 2 Then '+ltrim(@EmployersID)+' Else 0 End Else
					'+ltrim(@EmployersID)+' end and ef.GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers
					Where EmployersID = '+ltrim(@EmployersID)+')))*/'
				END
		END
		Else If (@ParamID = 3)
			BEGIN
				If @NYFlag = 0
					BEGIN
						Set @TableName = 'Products'
						Set @WhereClause = ' Where ((ecm.ProductsID = 0 and ecm.EmployersID =  '+ltrim(@EmployersID)+') or (ecm.EmployersID is Null)) and eedm.ProductTypeID = 0 and eedm.CurrentAEFlag in (0,2)  and
						(eedm.eeFeaturesID = 0) '
						/**OR eedm.eeFeaturesID in (Select ef.eeFeaturesID from
						'+ltrim(@CampDBName)+'.dbo.eeFeatures eef INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef
						ON ef.eeFeaturesID = eef.eeFeaturesID and ef.EmployersID = Case eef.FeatureBelongToID When 0 Then
						Case eef.CategoryID When 2 Then '+ltrim(@EmployersID)+' Else 0 End
						 Else
						'+ltrim(@EmployersID)+' end and ef.GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers
						Where EmployersID = '+ltrim(@EmployersID)+')))**/
					END
				Else If @NYFlag = 1
					BEGIN
						Set @TableName = 'NextYearProducts'
						Set @WhereClause = ' Where ((ecm.ProductsID = 0 and ecm.EmployersID =  '+ltrim(@EmployersID)+') or (ecm.EmployersID is Null)) and eedm.ProductTypeID = 0 and eedm.CurrentAEFlag = 1 and
						(eedm.eeFeaturesID = 0) '
						/**OR eedm.eeFeaturesID in (Select ef.eeFeaturesID from
						'+ltrim(@CampDBName)+'.dbo.eeFeatures eef INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef
						ON ef.eeFeaturesID = eef.eeFeaturesID and ef.EmployersID = Case eef.FeatureBelongToID When 0 Then Case eef.CategoryID When 2 Then '+ltrim(@EmployersID)+' Else 0 End  Else
						'+ltrim(@EmployersID)+' end  and ef.GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers
						Where EmployersID = '+ltrim(@EmployersID)+')))**/
					END
				Else
					BEGIN
						Set @TableName = 'Products'
						Set @WhereClause = 'Where ((ecm.ProductsID = 0 and ecm.EmployersID =  '+ltrim(@EmployersID)+') or (ecm.EmployersID is Null)) and eedm.CurrentAEFlag in (0,2) and
						(eedm.eeFeaturesID = 0)' 
						
						/**OR eedm.eeFeaturesID in (Select ef.eeFeaturesID from
						'+ltrim(@CampDBName)+'.dbo.eeFeatures eef INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef
						ON ef.eeFeaturesID = eef.eeFeaturesID and ef.EmployersID = Case eef.FeatureBelongToID When 0 Then Case eef.CategoryID When 2 Then '+ltrim(@EmployersID)+' Else 0 End Else
						'+ltrim(@EmployersID)+' end and ef.GroupEmployerID = (Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers
						Where EmployersID = '+ltrim(@EmployersID)+')))**/
					END
			END

	/** 3/13/2003 START
	Set @cmd = 'Select ecm.EmployersID,ecm.eeASPPageID,eedm.ASPPageName,ecm.eeASPSectionID,ecm.eeASPSectionName,
				ecm.eeFeaturesID,
				(Select Name from '+ltrim(@CampDBName)+'.dbo.eeFeatures Where eeFeaturesID = ecm.eeFeaturesID) as Name,
				ecm.BenDepFlag,ecm.CurrentAEFlag,
				ecm.PersonsAdminFlag,ecm.Message,ecm.EmployerKey,ecm.AuditLogonID,ecm.DataChangeDate,ecm.ProductsID,
				(Select ProductName from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = ecm.ProductsID) as ProductName,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo
				where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon where CNFLogonID = ecm.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage ecm
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeDefaultMessage eedm ON ecm.eeASPPageID = eedm.eeASPPAgeID
				and ecm.eeASPSectionID = eedm.eeASPSectionID and ecm.eeFeaturesID = eedm.eeFeaturesID
			and ecm.EmployersID =  '+ltrim(@EmployersID)+' and  '+ltrim(@WhereClause)
			--+' Order By ProductsID '
	**/
	If @ParamID  in (0,3)
	Set @cmd = 'Select	eedm.eeASPPageID,eedm.ASPPageName,eedm.eeASPSectionID,eedm.eeASPSectionName,eedm.eeFeaturesID,
		(Select Name from '+ltrim(@CampDBName)+'.dbo.eeFeatures Where eeFeaturesID = eedm.eeFeaturesID) as Name,
		eedm.BenDepFlag,eedm.CurrentAEFlag,eedm.PersonsAdminFlag,eedm.Message as SysMessage, ecm.Message as Message,
		ecm.EmployerKey,ecm.AuditLogonID,ecm.DataChangeDate,ecm.ProductsID,ecm.EmployersID,
		(Select ProductName from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = ecm.ProductsID) as ProductName,
		(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon where CNFLogonID = ecm.AuditlogonID)) as LastLogonName
	from	'+ltrim(@CampDBName)+'.dbo.eeDefaultMessage eedm
		LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage ecm ON ecm.eeASPPageID = eedm.eeASPPAgeID and ecm.eeASPSectionID = eedm.eeASPSectionID and ecm.eeFeaturesID = eedm.eeFeaturesID and  ecm.EmployersID = '+ltrim(@EmployersID)+'
	'+ltrim(@WhereClause)
	Else If @ParamID = 1
	Set @cmd = '	Select eedm.eeASPPageID,eedm.ASPPageName,eedm.eeASPSectionID,eedm.eeASPSectionName,eedm.eeFeaturesID,
		(Select Name from '+ltrim(@CampDBName)+'.dbo.eeFeatures Where eeFeaturesID = eedm.eeFeaturesID) as Name,
		eedm.BenDepFlag,eedm.CurrentAEFlag,eedm.PersonsAdminFlag,eedm.Message as SysMessage,
		Case isnull(ecm.EmployersID,0) When 0  Then eedm.Message Else ecm.Message End as Message,
		ecm.EmployerKey,ecm.AuditLogonID,ecm.DataChangeDate,ecm.ProductsID,ecm.EmployersID,
		(Select ProductName from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = ecm.ProductsID) as ProductName,
		(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo
		where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon where CNFLogonID = ecm.AuditlogonID)) as LastLogonName
		from '+ltrim(@CampDBName)+'.dbo.eeDefaultMessage eedm INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage ecm
		ON ecm.eeASPPageID = eedm.eeASPPAgeID and ecm.eeASPSectionID = eedm.eeASPSectionID and ecm.eeFeaturesID = eedm.eeFeaturesID
		and ecm.EmployersID =  '+ltrim(@EmployersID)+' and  '+ltrim(@WhereClause)

	If @ParamID = 0
		Set @cmd = @cmd + '  Order by eedm.eeASPPageID,eedm.eeASPSectionID,eedm.eeFeaturesID  '

	/** 3/13/2003 END **/
	--print @cmd
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
Grant Execute on stp_S_EmployersCustomizeMessage to configuser
GO