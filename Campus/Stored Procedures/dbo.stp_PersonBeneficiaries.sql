SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonBeneficiaries]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonBeneficiaries]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonBeneficiaries
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/19/2002
DESCRIPTION:	Will return all beneficiary for person 
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonBeneficiaries]
(
	@intPersonsID	INT
)
WITH ENCRYPTION
AS
SELECT 	Distinct D.*, DR.RelationType, R.RelationShipName 
FROM 	Dependents D, 
	EmployerDependentRelation R , eeDependentRelation DR, Persons P
WHERE d.eeDependentRelationID =  R.eeDependentRelationID and 
	DR.eeDependentRelationID =  R.eeDependentRelationID and
	D.PersonsID = p.PersonsID and r.EmployersID = p.EmployersID
	AND D.PersonsID = @intPersonsID
	AND isBeneficiary & 0x01 = 0x01    

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonBeneficiaries]  TO [eeCampus]
GO