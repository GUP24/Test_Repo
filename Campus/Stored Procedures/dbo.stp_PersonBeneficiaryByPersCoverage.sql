SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonBeneficiaryByPersCoverage]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonBeneficiaryByPersCoverage]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonBeneficiaryByPersCoverage
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonBeneficiaryByPersCoverage]
(
	@intPersonsID	INT
)
WITH ENCRYPTION
AS
SELECT 	Dep.*,
	b.IsPrimary,
	b.Percentage,
	Rel.RelationShipName 
FROM 	Dependents Dep 
INNER JOIN eeDependentRelation Rel ON Dep.eeDependentRelationID = Rel.eeDependentRelationID
LEFT OUTER JOIN BeneficiaryCoveragePercents b ON Dep.DependentsID = b.DependentsID 
LEFT OUTER JOIN PersonCoverage pcov ON b.PersonsID = pcov.PersonsCoverageID 
AND Dep.PersonsID = pcov.PersonsID 
WHERE Dep.PersonsID =  @intPersonsID
AND Dep.IsBeneficiary & 0x01 = 0x01
    

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonBeneficiaryByPersCoverage]  TO [eeCampus]
GO