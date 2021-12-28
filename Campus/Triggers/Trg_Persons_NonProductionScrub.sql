if exists (SELECT * FROM dbo.sysobjects WHERE id = object_id(N'[dbo].[Trg_Persons_NonProductionScrub]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_Persons_NonProductionScrub]
GO

SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER [Trg_Persons_NonProductionScrub] ON dbo.Persons 
AFTER INSERT, UPDATE
AS


IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

DECLARE @intPersonsID int, @intPersonsIDStr varchar(6), @strSSN char(11), 
	@intRecordCount int, @intRecordPosition int, @UpdateNumber money

DECLARE curPersonScrub cursor fast_forward FOR
	SELECT	PersonsID
	FROM	Inserted

OPEN curPersonScrub
FETCH NEXT FROM curPersonScrub into @intPersonsID

WHILE @@FETCH_STATUS = 0
	BEGIN

		SET @intPersonsIDStr=convert(varchar(6),@intPersonsID)

		SELECT   @strSSN = 
		      CASE len(@intPersonsIDStr)
		         WHEN 1 THEN '000-00-000' + @intPersonsIDStr
		         WHEN 2 THEN '000-00-00' + @intPersonsIDStr
		         WHEN 3 THEN '000-00-0' + @intPersonsIDStr
		         WHEN 4 THEN '000-00-' + @intPersonsIDStr
		         WHEN 5 THEN '000-0' + left(@intPersonsIDStr,1) + '-' + right(@intPersonsIDStr,4)
		         ELSE '000-' + left(@intPersonsIDStr,2) + '-' + right(@intPersonsIDStr,4) 
		      END

		UPDATE 	p 
		SET 	DataChangeDate = getdate(), 
			email = 'moxie@vector1209.com', 
			SSN = @strSSN
		FROM 	Inserted i 
			INNER JOIN Persons p ON i.PersonsID = p.PersonsID
		WHERE 	i.PersonsID = @intPersonsID
		
		SELECT  @UpdateNumber = max(dual) + 0.0001 FROM dual

		INSERT INTO PersonsHistory
		SELECT *,@UpdateNumber, GetDate() FROM inserted

		UPDATE dual SET dual = @UpdateNumber

		FETCH NEXT FROM curPersonScrub into @intPersonsID
	END
CLOSE curPersonScrub
DEALLOCATE curPersonScrub

END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

