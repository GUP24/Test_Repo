SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_PartOfEmployerCopy') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_PartOfEmployerCopy
GO

/********************************************************************

Name: cfg_Copy_PartOfEmployerCopy

Author: Simon Shortman
Date created: 08/02/2002

Function Description: Determines if an EmployerCopy Is In Progress
                           
Parameters: 
            SourceEmployerID int
            DestEmployerID   int
            JobNumber        int 

Implementation note: 
                     This SP is only called by other Copy SPs, it is never called from middleware code. 

Modification History:
Date			Modified By		Description
<<none>>     					


********************************************************************/

create procedure dbo.cfg_Copy_PartOfEmployerCopy  (
    @SourceEmployersID int,
    @DestEmployersID int,
    @JobNumber int
)
as

SET NOCOUNT ON

declare @PartOfEmployerCopy tinyint

    Set @PartOfEmployerCopy = (SELECT case DestinationID when @DestEmployersID then 1 else 0 end FROM [dbo].[CNF_CopyAdditionalInfo] WHERE SourceID = @SourceEmployersID and CNFTableKeysID = 7 and JobID = isnull(@JobNumber, -1))

RETURN isnull(@PartOfEmployerCopy, 0)
