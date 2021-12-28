SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_GroupEmployerList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_GroupEmployerList]
GO

Create Procedure stp_S_GroupEmployerList
	@LogonID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/13/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of valid groups that a user can select for the definition.

	Modification Date		: 6/17/2002
	Modified By		: Yogesh P
	Description		: This modification is done  to manage the new logic in Campus
	
	Modification Date		: 12/30/2002
	Modified By		: Yogesh P
	Description		: This procedure returna a SelfGroupFlag that indicates whether the group is defined with Self as Group

**/


/** Test Variable Definition
Declare	@LogonID int
Declare	@CNFServerInfoID int
Set @LogonID = 1
Set @CNFServerInfoID = 2
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Default int
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Select @Default = g.CNFIsDefault  from CNF_Groups g INNER JOIN
			CNF_Logon l ON l.CNFGroupID = g.CNFGroupID and l.CNFLogonID = ltrim(@LogonID)

	/* The Condition that the GroupEmployer which are Self as Grouip is editable is removed as we are allowing association to the "Self as Group"
		-- 08/28/2002 -- Yogesh P  Change Request By : Raymond */
	If @Default = 0
		Set @cmd = 'Select Distinct  g.GroupEmployerID,g.GroupEmployerName,ConfigGroupName = NULL,
				Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.Employers Where GroupEmployerID = g.GroupEmployerID and
					GroupEmployerTypeFlag = 0) When 0 Then 0 Else 1 End as SelfGroupFlag
							from '+ltrim(@CampDBName)+'.dbo.GroupEmployer g
							INNER JOIN CNF_Logon l ON l.CNFGroupID = convert(int,g.ConfigID) and l.CNFLogonID = '+ltrim(@LogonID)+'	
							Order By g.GroupEmployerName '
							--and e.GroupEmployerTypeFlag = 1
--					INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e on g.GroupEmployerID = e.GroupEmployerID 							
	Else
		Set @cmd = 'Select  DISTINCT g.GroupEmployerID,g.GroupEmployerName,cg.CNFGroupName as ConfigGroupName,
						Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.Employers Where GroupEmployerID = g.GroupEmployerID and
					GroupEmployerTypeFlag = 0) When 0 Then 0 Else 1 End as SelfGroupFlag
						from '+ltrim(@CampDBName)+'.dbo.GroupEmployer g
						INNER JOIN CNF_Logon l ON l.CNFGroupID = convert(int,g.ConfigID)						
						INNER JOIN CNF_Groups cg ON cg.CNFGroupID = l.CNFGroupID
						Order By cg.CNFGroupName,g.GroupEmployerName'
	--and e.GroupEmployerTypeFlag = 1
		--				INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e on g.GroupEmployerID = e.GroupEmployerID 	
/** This code retrieves the group based on the Employers that has been defined for the group **/	
/**				INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e ON  e.GroupEmployerID = g.GroupEmployerID
				INNER JOIN CNF_ClientGroups cg ON cg.CNFClientID = e.ConfigID
				INNER JOIN CNF_Logon l ON l.CNFGroupID = cg.CNFGroupID and l.CNFLogonID = '+ltrim(@LogonID)+'
			UNION
			Select g.GroupEmployerID,g.GroupEmployerName from '+ltrim(@CampDBName)+'.dbo.GroupEmployer g
					Where g.GroupEmployerID NOT IN (Select e.GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers e)
			Order By g.GroupEmployerName '**/
	Exec (@cmd)

END


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_GroupEmployerList to configuser
GO
 
